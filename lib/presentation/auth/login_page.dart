// lib/presentation/auth/login_page.dart
//
// ============================================================================
// 🔐 LOGIN PAGE — THIX (charte HUB : neutre _Ui, pilules noires, logo peint) — v4
// ============================================================================
// ✅ v4 : design aligné network_pro_home — fond blanc/noir, inputs soft,
//    CTA pilule noire, dialogs radius 20, toasts pill, logo THIX CustomPaint
// ✅ v3 : plus jamais d'écran "mort" après une déconnexion
//    • chargement LOCAL (_signingIn) dès le clic, au lieu du provider global
//    • timeout sur CHAQUE appel réseau + message "erreur réseau"
//    • reset d'un provider d'auth resté bloqué + resynchro du routeur
//    • logs [Login] ⏳/✓/✗ avec durée de chaque étape
// ✅ FIX Google : redirectTo = thix://login-callback (deep link) sur mobile
// ✅ FIX Google : écoute de la session AVANT l'ouverture du navigateur
// ✅ FIX Google : annulation détectée au retour dans l'app
// ✅ FIX : 2FA activée mais non supportée → déconnexion
// ✅ Anti-bot : honeypot hors écran + timing tolérant + rate limit silencieux
// ✅ Rate limiting serveur (check_login_allowed) = source de vérité
// ✅ Sécurité : liste noire, statuts de compte, journalisation
// ============================================================================

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthException;
import 'package:url_launcher/url_launcher.dart' show LaunchMode;

import 'package:thix_id/auth/auth_controller.dart' as legacy_auth show AuthController;
import 'package:thix_id/auth/supabase_auth_manager.dart'
    show AuthException, AuthErrorCode;
import 'package:thix_id/core/security/security_reporter.dart';
import 'package:thix_id/features/auth/presentation/providers/auth_controller.dart';
import 'package:thix_id/l10n/app_localizations.dart';
import 'package:thix_id/models/account_type.dart';
import 'package:thix_id/models/app_user.dart';
import 'package:thix_id/nav.dart';

// ════════════════════════════════════════════════════════════════════════════
// 🎨 PALETTE NEUTRE — copie exacte de network_pro_home (_Ui) + accents HUB
// ════════════════════════════════════════════════════════════════════════════
class _Ui {
  static const Color live = Color(0xFFE5484D);
  static bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color bg(BuildContext c) => dark(c) ? const Color(0xFF000000) : Colors.white;
  static Color soft(BuildContext c) => dark(c) ? const Color(0xFF1C1C1E) : const Color(0xFFF4F4F5);
  static Color text(BuildContext c) => dark(c) ? Colors.white : const Color(0xFF111111);
  static Color grey(BuildContext c) => dark(c) ? const Color(0xFFA1A1AA) : const Color(0xFF6B6B70);
  static Color line(BuildContext c) => dark(c) ? const Color(0xFF2C2C2E) : const Color(0xFFE8E8EA);
}

const Color _kGreen = Color(0xFF22C55E);
const Color _kGold = Color(0xFFF59E0B);

// ════════════════════════════════════════════════════════════════════════════
// CONSTANTS — UX-first (les protections serveur restent strictes)
// ════════════════════════════════════════════════════════════════════════════
const int _kResetCooldownDuration = 30;
const int _kMaxEmailLength = 254;
const int _kMinPasswordLength = 8;
const int _kMaxPasswordLength = 128;
const int _kMaxOtpLength = 8;
const int _kMaxIdentifierLength = 100;

const int _kMinFormFillSeconds = 1;
const int _kMaxSubmissionsPerMinute = 15;

const int _kUiBurstMaxAttempts = 5;
const int _kUiBurstWindowSeconds = 60;
const int _kUiBurstPauseSeconds = 10;

const int _kResetMaxAttempts = 5;
const int _kResetLockSeconds = 300;

const int _kGoogleAuthTimeoutSeconds = 60;
const int _kGoogleMaxAttempts = 8;
const int _kGoogleLockSeconds = 600;

const Duration _kNetTimeout = Duration(seconds: 10);
const Duration _kSignInTimeout = Duration(seconds: 30);
const Duration _kFireAndForgetTimeout = Duration(seconds: 6);

/// Deep link de retour OAuth (scheme "thix" déclaré dans le Manifest Android).
const String _kOAuthRedirect = 'thix://login-callback';

// ════════════════════════════════════════════════════════════════════════════
// i18n FALLBACK (défauts [EN, FR]) — inchangé
// ════════════════════════════════════════════════════════════════════════════
const Map<String, List<String>> _kLoginFb = {
  'login_title_short': ['Log In', 'Connexion'],
  'login_seconds_suffix': ['s', 's'],
  'login_error_too_many_attempts': [
    'Too many attempts. Try again in {0}.',
    'Trop de tentatives. Réessayez dans {0}.',
  ],
  'login_minutes_short': ['min', 'min'],
  'login_error_suspended': [
    'This account is suspended. Contact support.',
    'Ce compte est suspendu. Contactez le support.',
  ],
  'login_error_not_active': [
    'This account is not yet active.',
    'Ce compte n’est pas encore actif.',
  ],
  'login_error_no_account': [
    'No account found with these details.',
    'Aucun compte trouvé avec ces informations.',
  ],
  'login_error_mfa_required': [
    'Two-factor authentication is required.',
    'L’authentification à deux facteurs est requise.',
  ],
  'login_error_locked': [
    'Access temporarily locked for security reasons.',
    'Accès temporairement verrouillé pour raison de sécurité.',
  ],
  'login_error_invalid_credentials': [
    'Incorrect identifier or password.',
    'Identifiant ou mot de passe incorrect.',
  ],
  'login_welcome_back': [
    'Sign in to your account',
    'Connectez-vous à votre compte',
  ],
  'auth_error_password_invalid_chars': [
    'Password contains invalid characters.',
    'Le mot de passe contient des caractères invalides.',
  ],
  'login_error_empty_otp': [
    'Enter the 8-digit code you received by email.',
    'Entrez le code à 8 chiffres reçu par email.',
  ],
  'login_or': ['OR', 'OU'],
  'login_google_button': [
    'Sign in with Google',
    'Se connecter avec Google',
  ],
  'login_google_cancelled': [
    'Google sign-in cancelled or timed out.',
    'Connexion Google annulée ou expirée.',
  ],
  'login_google_failed': [
    'Google sign-in failed. Please try again.',
    'La connexion Google a échoué. Veuillez réessayer.',
  ],
};

String _tx(BuildContext ctx, String key, {List<String>? args}) {
  final l10n = AppLocalizations.of(ctx);
  var out = l10n.t(key);
  if (out.isEmpty || out == key) {
    final fb = _kLoginFb[key];
    if (fb == null) return key;
    out = Localizations.localeOf(ctx).languageCode == 'fr' ? fb[1] : fb[0];
  }
  if (args != null) {
    for (var i = 0; i < args.length; i++) {
      out = out.replaceAll('{$i}', args[i]);
    }
  }
  return out;
}

String _fmtWait(BuildContext ctx, int seconds) {
  if (seconds >= 60) {
    return '${(seconds / 60).ceil()} ${_tx(ctx, 'login_minutes_short')}';
  }
  return '$seconds${_tx(ctx, 'login_seconds_suffix')}';
}

// ════════════════════════════════════════════════════════════════════════════
// RÉSEAU — timeout + log de durée
// ════════════════════════════════════════════════════════════════════════════
Future<T> _timed<T>(
  String label,
  Future<T> Function() fn, {
  Duration timeout = _kNetTimeout,
}) async {
  final sw = Stopwatch()..start();
  debugPrint('[Login] ⏳ $label…');
  try {
    final r = await fn().timeout(timeout);
    debugPrint('[Login] ✓ $label (${sw.elapsedMilliseconds} ms)');
    return r;
  } catch (e) {
    debugPrint('[Login] ✗ $label (${sw.elapsedMilliseconds} ms): $e');
    rethrow;
  }
}

// ════════════════════════════════════════════════════════════════════════════
// THROTTLE LOCAL — garde-fou UI uniquement
// ════════════════════════════════════════════════════════════════════════════
class _Throttle {
  _Throttle._();

  static Future<int> blockedSeconds(String key) async {
    try {
      final p = await SharedPreferences.getInstance();
      final until = p.getInt('thix_thr_${key}_until') ?? 0;
      final r = ((until - DateTime.now().millisecondsSinceEpoch) / 1000).ceil();
      if (r <= 0) {
        if (until != 0) await p.remove('thix_thr_${key}_until');
        return 0;
      }
      return r;
    } catch (_) {
      return 0;
    }
  }

  static Future<void> hit(String key, int max, int lockSeconds) async {
    try {
      final p = await SharedPreferences.getInstance();
      final n = (p.getInt('thix_thr_${key}_n') ?? 0) + 1;
      if (n >= max) {
        await p.setInt(
          'thix_thr_${key}_until',
          DateTime.now().millisecondsSinceEpoch + lockSeconds * 1000,
        );
        await p.setInt('thix_thr_${key}_n', 0);
      } else {
        await p.setInt('thix_thr_${key}_n', n);
      }
    } catch (_) {}
  }

  static Future<void> clear(String key) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.remove('thix_thr_${key}_n');
      await p.remove('thix_thr_${key}_until');
    } catch (_) {}
  }
}

// ════════════════════════════════════════════════════════════════════════════
// VALIDATORS — inchangés
// ════════════════════════════════════════════════════════════════════════════
class _LoginValidators {
  _LoginValidators._();

  static final RegExp _ctrlKeepTab = RegExp(r'[\x00-\x08\x0B-\x1F\x7F]');
  static final RegExp _bidi = RegExp(
    r'[\u200B\u200E\u200F\u202A-\u202E\u2066-\u2069\uFEFF]',
  );
  static final RegExp _tags = RegExp(r'<[a-zA-Z/!?][^>]*>');
  static final RegExp _jsScheme =
      RegExp(r'(javascript|vbscript)\s*:', caseSensitive: false);
  static final RegExp _onHandler =
      RegExp(r'on\w+\s*=', caseSensitive: false);

  static String sanitize(String? input, {int maxLength = 500}) {
    if (input == null || input.trim().isEmpty) return '';
    var s = input;
    if (s.contains('<')) {
      final doc = html_parser.parse(s);
      s = doc.body?.text ?? s;
    }
    s = s
        .replaceAll(_tags, '')
        .replaceAll(_jsScheme, '')
        .replaceAll(_onHandler, '')
        .replaceAll(_ctrlKeepTab, '')
        .replaceAll(_bidi, '')
        .trim();
    if (s.length > maxLength) {
      var end = maxLength;
      final unit = s.codeUnitAt(end - 1);
      if (unit >= 0xD800 && unit <= 0xDBFF) end--;
      s = s.substring(0, end);
    }
    return s;
  }

  static bool isSafePassword(String p) =>
      p.length <= _kMaxPasswordLength &&
      !_ctrlKeepTab.hasMatch(p) &&
      !_bidi.hasMatch(p);

  static bool looksLikePhone(String s) =>
      RegExp(r'^\+?[0-9][0-9\s\-]{7,}$').hasMatch(sanitize(s, maxLength: 50));

  static bool looksLikeEmail(String s) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
          .hasMatch(sanitize(s, maxLength: _kMaxEmailLength));

  static bool looksLikeThixId(String s) =>
      RegExp(r'^THIX-[A-Z0-9\-]{6,}$', caseSensitive: false)
          .hasMatch(sanitize(s, maxLength: 64));
}

// ════════════════════════════════════════════════════════════════════════════
// ANTI-BOT ENGINE — silencieux
// ════════════════════════════════════════════════════════════════════════════
class _AntiBotEngine {
  _AntiBotEngine() : _formOpenedAt = DateTime.now();

  final DateTime _formOpenedAt;
  String _honeypot = '';
  final List<DateTime> _submissionAttempts = [];

  void setHoneypot(String v) => _honeypot = v;

  bool isLikelyHuman() {
    if (_honeypot.trim().isNotEmpty) {
      debugPrint('[AntiBot] 🤖 honeypot filled');
      return false;
    }
    if (kIsWeb) {
      final elapsed = DateTime.now().difference(_formOpenedAt).inSeconds;
      if (elapsed < _kMinFormFillSeconds) {
        debugPrint('[AntiBot] 🤖 too fast ($elapsed s)');
        return false;
      }
    }
    _submissionAttempts.add(DateTime.now());
    _submissionAttempts.removeWhere(
      (t) => DateTime.now().difference(t).inSeconds > 60,
    );
    if (_submissionAttempts.length > _kMaxSubmissionsPerMinute) {
      debugPrint('[AntiBot] 🤖 burst rate hit');
      return false;
    }
    return true;
  }

  void registerFailure() {
    _submissionAttempts.add(DateTime.now());
  }
}

// ════════════════════════════════════════════════════════════════════════════
// AUTH ERROR TRANSLATOR — inchangé
// ════════════════════════════════════════════════════════════════════════════
String _translateAuthError(Object e, AppLocalizations l10n) {
  if (e is TimeoutException) {
    return l10n.t('auth_error_network');
  }

  if (e is AuthException) {
    switch (e.code) {
      case AuthErrorCode.identifierRequired:
        return l10n.t('auth_error_identifier_required');
      case AuthErrorCode.passwordRequired:
        return l10n.t('auth_error_password_required');
      case AuthErrorCode.thixIdLoginNotAvailable:
        return l10n.t('auth_error_thix_id_login_not_available');
      case AuthErrorCode.invalidEmail:
        return l10n.t('auth_error_invalid_email');
      case AuthErrorCode.passwordTooShort:
        final min = e.data?['minLength'] ?? 8;
        return '${l10n.t('auth_error_password_too_short')} $min';
      case AuthErrorCode.signInFailed:
        return l10n.t('auth_error_sign_in_failed');
      case AuthErrorCode.emailNotVerified:
        return l10n.t('auth_error_email_not_verified');
      case AuthErrorCode.serverMisconfiguration:
        return l10n.t('auth_error_server_misconfiguration');
      case AuthErrorCode.rateLimit:
        return l10n.t('auth_error_rate_limit');
      case AuthErrorCode.networkError:
        return l10n.t('auth_error_network');
      case AuthErrorCode.technicalError:
        return l10n.t('auth_error_technical');
      case AuthErrorCode.sessionExpired:
        return l10n.t('auth_error_session_expired');
      default:
        return l10n.t('auth_error_technical');
    }
  }

  final msg = e.toString().toLowerCase();
  if (msg.contains('account_suspended') || msg.contains('suspended')) {
    return l10n.t('login_error_suspended');
  }
  if (msg.contains('account_not_active') || msg.contains('not active')) {
    return l10n.t('login_error_not_active');
  }
  if (msg.contains('aucun compte trouvé') ||
      msg.contains('phone_resolution_failed')) {
    return l10n.t('login_error_no_account');
  }
  if (msg.contains('mfa_required') || msg.contains('two_fa')) {
    return l10n.t('login_error_mfa_required');
  }
  if (msg.contains('user_not_found_after_login')) {
    return l10n.t('auth_error_sign_in_failed');
  }
  if (msg.contains('login_locked')) {
    return l10n.t('login_error_locked');
  }
  if (msg.contains('invalid login') || msg.contains('invalid credentials')) {
    return l10n.t('login_error_invalid_credentials');
  }

  debugPrint('[Login] ⚠️ Unmapped error: $e');
  return l10n.t('auth_error_technical');
}

// ════════════════════════════════════════════════════════════════════════════
// 🖌️ LOGO THIX — peint (carré noir arrondi + glyphe τ + point), sans asset
// ════════════════════════════════════════════════════════════════════════════
class _ThixLogoPainter extends CustomPainter {
  const _ThixLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final fill = Paint()..color = const Color(0xFF0A0A0A);
    final whiteFill = Paint()..color = Colors.white;
    final whiteStroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Fond noir arrondi (squircle)
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(w * 0.24)),
      fill,
    );

    // Barre supérieure (parallélogramme incliné à gauche)
    final bar = Path()
      ..moveTo(w * 0.18, h * 0.345)
      ..lineTo(w * 0.27, h * 0.255)
      ..lineTo(w * 0.72, h * 0.255)
      ..lineTo(w * 0.655, h * 0.345)
      ..close();
    canvas.drawPath(bar, whiteFill);

    // Hampe + crochet (trait épais arrondi)
    final stem = Path()
      ..moveTo(w * 0.505, h * 0.30)
      ..lineTo(w * 0.415, h * 0.50)
      ..quadraticBezierTo(w * 0.375, h * 0.60, w * 0.42, h * 0.665)
      ..quadraticBezierTo(w * 0.47, h * 0.725, w * 0.575, h * 0.70)
      ..quadraticBezierTo(w * 0.66, h * 0.68, w * 0.715, h * 0.60);
    canvas.drawPath(stem, whiteStroke);

    // Pointe / queue (triangle blanc)
    final tail = Path()
      ..moveTo(w * 0.70, h * 0.575)
      ..lineTo(w * 0.775, h * 0.82)
      ..lineTo(w * 0.585, h * 0.685)
      ..close();
    canvas.drawPath(tail, whiteFill);

    // Point en haut à droite
    canvas.drawCircle(Offset(w * 0.795, h * 0.20), w * 0.052, whiteFill);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ThixLogo extends StatelessWidget {
  final double size;
  const _ThixLogo({this.size = 84});

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: const _ThixLogoPainter(),
      );
}

// ════════════════════════════════════════════════════════════════════════════
// 🖌️ LOGO GOOGLE (peint, sans asset) — inchangé
// ════════════════════════════════════════════════════════════════════════════
class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  static double _rad(double deg) => deg * math.pi / 180.0;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final stroke = size.shortestSide * 0.20;
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    void segment(Color color, double startDeg, double sweepDeg) {
      canvas.drawArc(
        rect,
        _rad(startDeg),
        _rad(sweepDeg),
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke,
      );
    }

    segment(const Color(0xFFEA4335), 195, 120);
    segment(const Color(0xFF4285F4), 315, 85);
    segment(const Color(0xFF34A853), 40, 90);
    segment(const Color(0xFFFBBC05), 130, 65);

    canvas.drawRect(
      Rect.fromLTWH(center.dx, center.dy - stroke / 2, radius + stroke / 2, stroke),
      Paint()..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GoogleLogo extends StatelessWidget {
  final double size;
  const _GoogleLogo({this.size = 20});

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: const _GoogleLogoPainter(),
      );
}

// ════════════════════════════════════════════════════════════════════════════
// DESIGN — CHAMP NEUTRE HUB (soft fill, border line, focus noir)
// ════════════════════════════════════════════════════════════════════════════
class _PremiumField extends StatefulWidget {
  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final bool isPassword;
  final TextInputType keyboardType;
  final bool readOnly;
  final VoidCallback? onTap;
  final Widget? trailing;
  final String? errorText;
  final String? helperText;
  final TextStyle? helperStyle;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final String? semanticsLabel;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  const _PremiumField({
    super.key,
    required this.label,
    this.hint = '',
    required this.icon,
    required this.controller,
    this.isPassword = false,
    this.keyboardType = TextInputType.text,
    this.readOnly = false,
    this.onTap,
    this.trailing,
    this.errorText,
    this.helperText,
    this.helperStyle,
    this.onChanged,
    this.inputFormatters,
    this.maxLength,
    this.semanticsLabel,
    this.autofillHints,
    this.textInputAction,
    this.onSubmitted,
  });

  @override
  State<_PremiumField> createState() => _PremiumFieldState();
}

class _PremiumFieldState extends State<_PremiumField> {
  late bool _obscured = widget.isPassword;

  OutlineInputBorder _border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c, width: w),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _Ui.grey(context))),
        const SizedBox(height: 6),
        Semantics(
          label: widget.semanticsLabel ?? widget.label,
          textField: true,
          child: TextFormField(
            controller: widget.controller,
            obscureText: _obscured,
            keyboardType: widget.keyboardType,
            readOnly: widget.readOnly,
            onTap: widget.onTap,
            onChanged: widget.onChanged,
            onFieldSubmitted: widget.onSubmitted,
            maxLength: widget.maxLength,
            inputFormatters: widget.inputFormatters,
            autofillHints: widget.autofillHints,
            textInputAction: widget.textInputAction,
            enableSuggestions: !widget.isPassword,
            autocorrect: !widget.isPassword,
            cursorColor: _Ui.text(context),
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: _Ui.text(context)),
            decoration: InputDecoration(
              counterText: '',
              hintText: widget.hint,
              errorText: widget.errorText,
              errorMaxLines: 3,
              errorStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _Ui.live),
              helperText: widget.helperText,
              helperStyle: widget.helperStyle ?? TextStyle(fontSize: 11, color: _Ui.grey(context)),
              hintStyle: TextStyle(fontSize: 13.5, color: _Ui.grey(context)),
              prefixIcon: Icon(widget.icon, size: 19, color: _Ui.grey(context)),
              suffixIcon: widget.trailing ??
                  (widget.isPassword
                      ? Semantics(
                          button: true,
                          label: _obscured
                              ? l10n.t('common_show_password')
                              : l10n.t('common_hide_password'),
                          child: IconButton(
                            splashRadius: 20,
                            icon: Icon(
                              _obscured ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                              size: 19,
                              color: _Ui.grey(context),
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() => _obscured = !_obscured);
                            },
                          ),
                        )
                      : null),
              filled: true,
              fillColor: _Ui.soft(context),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              border: _border(Colors.transparent),
              enabledBorder: _border(_Ui.line(context)),
              focusedBorder: _border(_Ui.text(context), 1.5),
              errorBorder: _border(_Ui.live, 1.4),
              focusedErrorBorder: _border(_Ui.live, 1.6),
            ),
          ),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// LOGIN PAGE
// ════════════════════════════════════════════════════════════════════════════
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage>
    with WidgetsBindingObserver {
  final _identifierC = TextEditingController();
  final _passwordC = TextEditingController();
  final _honeyC = TextEditingController();
  late final _AntiBotEngine _antiBot = _AntiBotEngine();

  bool _rememberMe = true;
  int _lockoutSecondsLeft = 0;
  Timer? _lockoutTimer;

  int _resetCooldown = 0;
  Timer? _resetCooldownTimer;

  bool _isInitialVerifying = true;
  Timer? _initWatchdog;

  bool _signingIn = false;

  bool _googleLoading = false;
  String? _identifierError;
  String? _passwordError;

  Completer<bool>? _googleWait;
  StreamSubscription<AuthState>? _googleSub;
  Timer? _googleTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _initWatchdog = Timer(const Duration(seconds: 6), () {
      if (mounted && _isInitialVerifying) {
        debugPrint('[Login] ⚠️ Initial verification watchdog released the screen');
        setState(() => _isInitialVerifying = false);
      }
    });

    _checkInitialSession();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepareFreshLogin());
  }

  Future<void> _checkInitialSession() async {
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session != null) {
        await ref
            .read(authControllerProvider.notifier)
            .refreshCurrentUser()
            .timeout(const Duration(seconds: 3));
      }
    } catch (e) {
      debugPrint('[Login] ⚠️ Initial session check failed: $e');
    } finally {
      if (mounted) setState(() => _isInitialVerifying = false);
    }
  }

  Future<void> _prepareFreshLogin() async {
    try {
      final hasSession = Supabase.instance.client.auth.currentSession != null;
      if (hasSession) return;

      final st = ref.read(authControllerProvider);
      if (st.isLoading || st.hasError) {
        debugPrint(
            '[Login] 🔄 Reset du provider d\'auth (loading=${st.isLoading}, error=${st.hasError})');
        ref.invalidate(authControllerProvider);
      }
      await _syncRouterController();
    } catch (e) {
      debugPrint('[Login] ⚠️ prepareFreshLogin: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _endGoogleWait(false);
    _identifierC.dispose();
    _passwordC.dispose();
    _honeyC.dispose();
    _lockoutTimer?.cancel();
    _resetCooldownTimer?.cancel();
    _initWatchdog?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _googleLoading) {
      Future.delayed(const Duration(seconds: 3), () {
        if (!mounted || !_googleLoading) return;
        if (Supabase.instance.client.auth.currentSession == null) {
          _endGoogleWait(false);
        }
      });
    }
  }

  // ── ATTENTE DU RETOUR GOOGLE ─────────────────────────────────────
  Future<bool> _beginGoogleWait() {
    _endGoogleWait(false);
    final c = Completer<bool>();
    _googleWait = c;
    _googleSub = Supabase.instance.client.auth.onAuthStateChange.listen((s) {
      if (s.event == AuthChangeEvent.signedIn && s.session != null) {
        _endGoogleWait(true);
      }
    });
    _googleTimer = Timer(
      const Duration(seconds: _kGoogleAuthTimeoutSeconds),
      () => _endGoogleWait(false),
    );
    return c.future;
  }

  void _endGoogleWait(bool ok) {
    _googleSub?.cancel();
    _googleSub = null;
    _googleTimer?.cancel();
    _googleTimer = null;
    final c = _googleWait;
    _googleWait = null;
    if (c != null && !c.isCompleted) c.complete(ok);
  }

  // ── FEEDBACK — toasts pill HUB ───────────────────────────────────
  void _snack(String message, Color bg, IconData icon, {int seconds = 4}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        ]),
        backgroundColor: bg,
        behavior: SnackBarBehavior.floating,
        shape: const StadiumBorder(),
        duration: Duration(seconds: seconds),
      ),
    );
  }

  void _showSuccess(String m) => _snack(m, _kGreen, Icons.check_circle_rounded);
  void _showInfo(String m) => _snack(m, const Color(0xFF111111), Icons.info_outline_rounded);
  void _showError(String m) {
    HapticFeedback.lightImpact();
    _snack(m, _Ui.live, Icons.error_outline_rounded);
  }

  // ── LOCKOUT ──────────────────────────────────────────────────────
  void _startLockoutTimer(int seconds) {
    _lockoutTimer?.cancel();
    setState(() => _lockoutSecondsLeft = seconds);
    debugPrint('[Login] 🔒 Lockout started: ${seconds}s');

    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_lockoutSecondsLeft <= 1) {
        timer.cancel();
        setState(() => _lockoutSecondsLeft = 0);
      } else {
        setState(() => _lockoutSecondsLeft -= 1);
      }
    });
  }

  void _startResetCooldown() {
    _resetCooldownTimer?.cancel();
    setState(() => _resetCooldown = _kResetCooldownDuration);

    _resetCooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resetCooldown <= 1) {
        timer.cancel();
        setState(() => _resetCooldown = 0);
      } else {
        setState(() => _resetCooldown -= 1);
      }
    });
  }

  // ── LOGGING ──────────────────────────────────────────────────────
  Future<void> _logLoginAttempt({
    required String identifier,
    required bool success,
    String? failureReason,
  }) async {
    try {
      final uid = Supabase.instance.client.auth.currentUser?.id;
      if (uid == null) return;

      await Supabase.instance.client.from('security_events').insert({
        'user_id': uid,
        'type': success ? 'login_success' : 'login_failed',
        'label': success ? 'Connexion réussie' : 'Échec de connexion',
        'metadata': {
          'identifier': _LoginValidators.sanitize(
            identifier,
            maxLength: _kMaxIdentifierLength,
          ),
          'failure_reason': failureReason,
          'timestamp': DateTime.now().toIso8601String(),
        },
        'created_at': DateTime.now().toIso8601String(),
      }).timeout(_kFireAndForgetTimeout);
    } catch (e) {
      debugPrint('[Login] ⚠️ Failed to log attempt: $e');
    }
  }

  // ── RATE LIMITING SERVEUR ────────────────────────────────────────
  Future<bool> _checkLoginAllowed(String identifier) async {
    try {
      final result = await _timed(
        'rpc check_login_allowed',
        () => Supabase.instance.client.rpc(
          'check_login_allowed',
          params: {'p_identifier': identifier},
        ),
      );
      final map = result is Map
          ? Map<String, dynamic>.from(result)
          : <String, dynamic>{};
      final allowed = map['allowed'] == true;
      if (!allowed) {
        final seconds = (map['seconds_remaining'] as num?)?.toInt() ?? 30;
        _startLockoutTimer(seconds);
      }
      return allowed;
    } catch (e) {
      debugPrint('[Login] ⚠️ check_login_allowed failed: $e');
      return true; // fail-open
    }
  }

  Future<void> _recordFailedLogin(String identifier) async {
    try {
      await Supabase.instance.client.rpc(
        'record_failed_login',
        params: {'p_identifier': identifier},
      ).timeout(_kFireAndForgetTimeout);
    } catch (e) {
      debugPrint('[Login] ⚠️ record_failed_login failed: $e');
    }
  }

  Future<void> _clearLoginAttempts(String identifier) async {
    try {
      await Supabase.instance.client.rpc(
        'clear_login_attempts',
        params: {'p_identifier': identifier},
      ).timeout(_kFireAndForgetTimeout);
    } catch (e) {
      debugPrint('[Login] ⚠️ clear_login_attempts failed: $e');
    }
  }

  // ── REDIRECT WEB (conserve le sous-dossier GitHub Pages) ─────────
  String _webRedirectBase() {
    final base = Uri.base;
    var path = base.path;
    try {
      final loc = GoRouterState.of(context).matchedLocation;
      if (loc.isNotEmpty && loc != '/' && path.endsWith(loc)) {
        path = path.substring(0, path.length - loc.length);
      }
    } catch (_) {}
    if (!path.endsWith('/')) path = '$path/';
    return base.origin + path;
  }

  // ── SYNCHRO DU CONTRÔLEUR LU PAR LE ROUTEUR ──────────────────────
  Future<void> _syncRouterController() async {
    try {
      await legacy_auth.AuthController.instance
          .refreshCurrentUser()
          .timeout(const Duration(seconds: 5));
    } catch (e) {
      debugPrint('[Login] ⚠️ router controller sync: $e');
    }
  }

  // ── CONTRÔLES POST-CONNEXION ─────────────────────────────────────
  Future<void> _routeAfterLogin(
    AppUser user,
    String identifier,
    AppLocalizations l10n, {
    required bool clearServerAttempts,
  }) async {
    final status = user.accountStatus?.toLowerCase() ?? '';
    if (status == 'deactivated' || status == 'pending_deletion') {
      await _logLoginAttempt(
        identifier: identifier,
        success: false,
        failureReason: 'account_suspended',
      );
      SecurityReporter.reportLoginBlocked(
        identifier: identifier.trim(),
        reason: 'compte désactivé / en suppression',
      );
      throw Exception('account_suspended');
    }

    final regStatus = user.registrationStatus?.toLowerCase() ?? '';
    const completedStatuses = {'completed', 'active'};
    if (!completedStatuses.contains(regStatus)) {
      await _logLoginAttempt(
        identifier: identifier,
        success: false,
        failureReason: 'registration_not_completed',
      );
      await _syncRouterController();
      if (!mounted) return;
      context.go('${AppRoutes.personalReg}?step=3');
      _showError(l10n.t('Erreur lors de la finalisation de l’inscription'));
      return;
    }

    if (user.twoFaEnabled == true) {
      await _logLoginAttempt(
        identifier: identifier,
        success: false,
        failureReason: 'mfa_required',
      );
      try {
        await ref
            .read(authControllerProvider.notifier)
            .signOut()
            .timeout(const Duration(seconds: 8));
      } catch (_) {
        try {
          await Supabase.instance.client.auth.signOut();
        } catch (_) {}
      }
      _showError(l10n.t('login_error_mfa_not_supported'));
      return;
    }

    await _logLoginAttempt(identifier: identifier, success: true);
    if (clearServerAttempts) {
      await _clearLoginAttempts(identifier.toLowerCase());
    }
    await _Throttle.clear('login_ui_burst');
    await _syncRouterController();
    if (!mounted) return;

    final target = user.accountType == AccountType.enterprise
        ? AppRoutes.enterpriseDashboard
        : AppRoutes.userDashboard;

    debugPrint('[Login] ✓ Sign in successful → $target');
    context.go(target);
  }

  // ── SIGN IN (mot de passe) ───────────────────────────────────────
  Future<void> _signIn() async {
    if (_signingIn) return;

    final l10n = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();

    _antiBot.setHoneypot(_honeyC.text);

    if (!_antiBot.isLikelyHuman()) {
      debugPrint('[Login] 🤖 dropped (anti-bot)');
      return;
    }

    final uiPause = await _Throttle.blockedSeconds('login_ui_burst');
    if (uiPause > 0) {
      if (!mounted) return;
      _showError(_tx(context, 'login_error_too_many_attempts',
          args: [_fmtWait(context, uiPause)]));
      return;
    }

    if (_lockoutSecondsLeft > 0) {
      debugPrint('[Login] ⚠️ Sign in blocked: lockout active');
      return;
    }

    setState(() {
      _identifierError = null;
      _passwordError = null;
    });

    final identifier = _LoginValidators.sanitize(
      _identifierC.text.trim(),
      maxLength: _kMaxIdentifierLength,
    );
    final password = _passwordC.text; // ne jamais sanitiser

    if (identifier.isEmpty) {
      setState(() => _identifierError = l10n.t('login_error_empty_fields'));
      return;
    }
    if (password.isEmpty) {
      setState(() => _passwordError = l10n.t('login_error_empty_fields'));
      return;
    }
    if (!_LoginValidators.isSafePassword(password)) {
      setState(
          () => _passwordError = l10n.t('auth_error_password_invalid_chars'));
      return;
    }

    setState(() => _signingIn = true);
    HapticFeedback.mediumImpact();

    try {
      final allowed = await _checkLoginAllowed(identifier.toLowerCase());
      if (!allowed) {
        if (mounted) {
          _showError(
            '${l10n.t('login_error_too_many_attempts_prefix')} '
            '$_lockoutSecondsLeft${_tx(context, 'login_seconds_suffix')}',
          );
        }
        return;
      }

      final authNotifier = ref.read(authControllerProvider.notifier);
      String finalIdentifier = identifier;

      if (_LoginValidators.looksLikePhone(identifier) &&
          !identifier.contains('@')) {
        try {
          final response = await _timed(
            'rpc resolve_phone_to_email',
            () => Supabase.instance.client.rpc(
              'resolve_phone_to_email',
              params: {'p_phone': identifier},
            ),
          );
          if (response is String && response.isNotEmpty) {
            finalIdentifier = response;
          } else {
            throw Exception('phone_resolution_failed');
          }
        } catch (e) {
          await _logLoginAttempt(
            identifier: identifier,
            success: false,
            failureReason: e is TimeoutException
                ? 'network_timeout'
                : 'phone_resolution_failed',
          );
          rethrow;
        }
      }

      final blocked = await _timed(
        'rpc is_blocked',
        () => Supabase.instance.client.rpc(
          'is_blocked',
          params: {
            'p_type': 'identifier',
            'p_value': finalIdentifier.toLowerCase(),
          },
        ),
      );
      if (blocked == true) {
        SecurityReporter.reportLoginBlocked(
          identifier: finalIdentifier,
          reason: 'identifiant en liste noire',
        );
        if (mounted) _showError(l10n.t('login_error_suspended'));
        return;
      }

      await _timed(
        'auth.signIn',
        () => authNotifier.signIn(
          identifier: finalIdentifier,
          password: password,
          rememberMe: _rememberMe,
        ),
        timeout: _kSignInTimeout,
      );

      if (!mounted) return;

      final user = ref.read(authControllerProvider).value;
      if (user == null) throw Exception('user_not_found_after_login');

      await _routeAfterLogin(
        user,
        finalIdentifier,
        l10n,
        clearServerAttempts: true,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('[Login] ❌ Sign in error: $e');
      if (!mounted) return;

      final isNetworkIssue = e is TimeoutException;
      final loginIdentifier = _identifierC.text.trim();
      final reason = isNetworkIssue
          ? 'network_timeout'
          : (e is AuthException ? e.code.name : e.toString());

      await _logLoginAttempt(
        identifier: loginIdentifier,
        success: false,
        failureReason: reason,
      );

      if (!isNetworkIssue) {
        SecurityReporter.reportLoginFailure(
          identifier: loginIdentifier,
          reason: reason,
        );
        await _recordFailedLogin(loginIdentifier.toLowerCase());
        await _Throttle.hit(
          'login_ui_burst',
          _kUiBurstMaxAttempts,
          _kUiBurstPauseSeconds,
        );
        _antiBot.registerFailure();
      }

      if (mounted) _showError(_translateAuthError(e, l10n));
    } finally {
      if (mounted) setState(() => _signingIn = false);
    }
  }

  // ── SIGN IN GOOGLE ───────────────────────────────────────────────
  Future<void> _signInWithGoogle() async {
    final l10n = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();

    if (_googleLoading || _signingIn || _lockoutSecondsLeft > 0) return;

    _antiBot.setHoneypot(_honeyC.text);
    if (!_antiBot.isLikelyHuman()) {
      debugPrint('[Login] 🤖 google dropped (anti-bot)');
      return;
    }
    if (!await _notBlocked('login_google')) return;
    await _Throttle.hit('login_google', _kGoogleMaxAttempts, _kGoogleLockSeconds);

    setState(() => _googleLoading = true);
    HapticFeedback.mediumImpact();

    try {
      final auth = Supabase.instance.client.auth;

      if (kIsWeb) {
        await auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: _webRedirectBase(),
          queryParams: const {'prompt': 'select_account'},
        );
        return;
      }

      final waitForSession = _beginGoogleWait();

      bool launched;
      try {
        launched = await auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: _kOAuthRedirect,
          authScreenLaunchMode: LaunchMode.externalApplication,
          queryParams: const {'prompt': 'select_account'},
        );
      } catch (e) {
        _endGoogleWait(false);
        rethrow;
      }
      if (!launched) {
        _endGoogleWait(false);
        throw Exception('google_launch_failed');
      }

      final ok = await waitForSession;
      if (!ok) {
        if (mounted) _showInfo(_tx(context, 'login_google_cancelled'));
        return;
      }

      if (!mounted) return;
      await ref
          .read(authControllerProvider.notifier)
          .refreshCurrentUser()
          .timeout(const Duration(seconds: 5));
      if (!mounted) return;

      final user = ref.read(authControllerProvider).value;
      if (user == null) throw Exception('user_not_found_after_login');

      await _routeAfterLogin(
        user,
        'google-oauth',
        l10n,
        clearServerAttempts: false,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('[Login] ❌ Google sign in error: $e');
      if (!mounted) return;
      final reason = e is AuthException ? e.code.name : e.toString();
      await _logLoginAttempt(
        identifier: 'google-oauth',
        success: false,
        failureReason: reason,
      );
      SecurityReporter.reportLoginFailure(
        identifier: 'google-oauth',
        reason: reason,
      );
      final msg = e.toString().toLowerCase();
      if (mounted) {
        _showError(
          msg.contains('google_launch_failed') || msg.contains('oauth')
              ? _tx(context, 'login_google_failed')
              : _translateAuthError(e, l10n),
        );
      }
    } finally {
      _endGoogleWait(false);
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  // ── PASSWORD RESET ───────────────────────────────────────────────
  Future<bool> _sendPasswordReset(String email) async {
    final l10n = AppLocalizations.of(context);

    if (!_antiBot.isLikelyHuman()) {
      debugPrint('[Login] 🤖 reset dropped (anti-bot)');
      return false;
    }

    if (!await _notBlocked('reset_send')) return false;
    await _Throttle.hit('reset_send', _kResetMaxAttempts, _kResetLockSeconds);

    try {
      await _timed(
        'auth.resetPasswordForEmail',
        () => Supabase.instance.client.auth.resetPasswordForEmail(email),
      );
      await _logLoginAttempt(
        identifier: email,
        success: true,
        failureReason: 'password_reset_requested',
      );
      _showInfo(l10n.t('login_reset_email_sent'));
    } catch (e) {
      debugPrint('[Login] ❌ Password reset failed: $e');
      _showError(_translateAuthError(e, l10n));
    }
    _startResetCooldown();
    return true;
  }

  Future<bool> _notBlocked(String key) async {
    final s = await _Throttle.blockedSeconds(key);
    if (s > 0 && mounted) {
      _showError(_tx(context, 'login_error_too_many_attempts',
          args: [_fmtWait(context, s)]));
      return false;
    }
    return true;
  }

  void _openForgotPasswordDialog() {
    HapticFeedback.selectionClick();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => _ForgotPasswordDialog(
        prefillEmail: _LoginValidators.looksLikeEmail(_identifierC.text)
            ? _identifierC.text.trim()
            : '',
        onSendReset: _sendPasswordReset,
        resetCooldown: _resetCooldown,
        logAttempt: _logLoginAttempt,
      ),
    );
  }

  void _handleBiometric(String type) {
    final l10n = AppLocalizations.of(context);
    HapticFeedback.mediumImpact();
    _showInfo(l10n.t('login_biometric_not_supported'));
  }

  // ── BUILD ───────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isLoading = _signingIn || _isInitialVerifying;

    return Scaffold(
      backgroundColor: _Ui.bg(context),
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            // 🍯 Honeypot hors écran
            Positioned(
              left: -3000,
              top: 0,
              width: 10,
              height: 10,
              child: ExcludeSemantics(
                child: ExcludeFocus(
                  child: TextField(
                    controller: _honeyC,
                    autofillHints: null,
                    enableSuggestions: false,
                    autocorrect: false,
                    keyboardType: TextInputType.url,
                  ),
                ),
              ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildBrandHeader(l10n),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildFormContent(isLoading, l10n),
                            const SizedBox(height: 20),
                            _buildSecurityBanner(l10n),
                            const SizedBox(height: 16),
                            Center(
                              child: Text(
                                'THIX ID · v3.6',
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: _Ui.grey(context), letterSpacing: 0.6),
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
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

  // ── MARQUE CENTRÉE : logo peint + wordmark THIX ──────────────────
  Widget _buildBrandHeader(AppLocalizations l10n) {
    return Semantics(
      header: true,
      label: 'THIX',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 44, 24, 4),
        child: Column(
          children: [
            const _ThixLogo(size: 84),
            const SizedBox(height: 18),
            Text(
              'THIX',
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
                color: _Ui.text(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.t('login_subtitle'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: _Ui.grey(context), height: 1.45),
            ),
          ],
        ),
      ),
    );
  }

  // ── FORMULAIRE ───────────────────────────────────────────────────
  Widget _buildFormContent(bool isLoading, AppLocalizations l10n) {
    final busy = isLoading || _googleLoading;
    final ctaDisabled = busy || _lockoutSecondsLeft > 0;
    final fg = ctaDisabled ? _Ui.grey(context) : _Ui.bg(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PremiumField(
          key: const ValueKey('identifier'),
          label: l10n.t('login_identifier_label'),
          hint: l10n.t('login_identifier_hint'),
          icon: Icons.badge_outlined,
          controller: _identifierC,
          keyboardType: TextInputType.emailAddress,
          maxLength: _kMaxIdentifierLength,
          errorText: _identifierError,
          autofillHints: const [AutofillHints.username],
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 16),

        _PremiumField(
          key: const ValueKey('password'),
          label: l10n.t('login_password_label'),
          hint: l10n.t('login_password_hint'),
          icon: Icons.lock_outline_rounded,
          controller: _passwordC,
          isPassword: true,
          maxLength: _kMaxPasswordLength,
          errorText: _passwordError,
          autofillHints: const [AutofillHints.password],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _signIn(),
        ),
        const SizedBox(height: 12),

        // Remember me + forgot password
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Semantics(
              button: true,
              label: l10n.t('login_remember_me'),
              checked: _rememberMe,
              child: GestureDetector(
                onTap: isLoading
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        setState(() => _rememberMe = !_rememberMe);
                      },
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: _rememberMe ? _Ui.text(context) : _Ui.bg(context),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: _rememberMe ? _Ui.text(context) : _Ui.line(context),
                          width: 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: _rememberMe ? _Ui.bg(context) : Colors.transparent,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      l10n.t('login_remember_me'),
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _Ui.grey(context)),
                    ),
                  ],
                ),
              ),
            ),
            Semantics(
              button: true,
              label: l10n.t('login_forgot_password'),
              child: GestureDetector(
                onTap: _openForgotPasswordDialog,
                child: Text(
                  l10n.t('login_forgot_password'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: _Ui.text(context),
                    decoration: TextDecoration.underline,
                    decorationThickness: 1.2,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // CTA principal — pilule noire HUB
        Semantics(
          button: true,
          label: l10n.t('login_button'),
          enabled: !ctaDisabled,
          child: SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: ctaDisabled ? null : _signIn,
              style: ElevatedButton.styleFrom(
                backgroundColor: _Ui.text(context),
                foregroundColor: _Ui.bg(context),
                disabledBackgroundColor: _Ui.soft(context),
                disabledForegroundColor: _Ui.grey(context),
                elevation: 0,
                shape: const StadiumBorder(),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isLoading) ...[
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(fg),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Flexible(
                    child: Text(
                      _lockoutSecondsLeft > 0
                          ? '${l10n.t('login_retry_in')} '
                              '$_lockoutSecondsLeft'
                              '${_tx(context, 'login_seconds_suffix')}'
                          : (isLoading
                              ? l10n.t('login_verifying')
                              : l10n.t('login_button')),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: fg, letterSpacing: 0.3),
                    ),
                  ),
                  if (!isLoading && _lockoutSecondsLeft == 0) ...[
                    const SizedBox(width: 8),
                    Icon(Icons.arrow_forward_rounded, size: 18, color: fg),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Séparateur « OR »
        Row(
          children: [
            Expanded(child: Divider(color: _Ui.line(context))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                _tx(context, 'login_or'),
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _Ui.grey(context), letterSpacing: 1.0),
              ),
            ),
            Expanded(child: Divider(color: _Ui.line(context))),
          ],
        ),
        const SizedBox(height: 16),

        // Bouton Google — pilule bordée
        Semantics(
          button: true,
          label: _tx(context, 'login_google_button'),
          enabled: !ctaDisabled,
          child: SizedBox(
            height: 54,
            child: OutlinedButton(
              onPressed: ctaDisabled ? null : _signInWithGoogle,
              style: OutlinedButton.styleFrom(
                backgroundColor: _Ui.bg(context),
                side: BorderSide(color: _Ui.line(context)),
                shape: const StadiumBorder(),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _googleLoading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: _Ui.text(context)),
                        )
                      : const _GoogleLogo(size: 20),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      _tx(context, 'login_google_button'),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, color: _Ui.text(context), fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Biométrie (stub conservé)
        Row(
          children: [
            Expanded(child: Divider(color: _Ui.line(context))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                l10n.t('login_biometric'),
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _Ui.grey(context), letterSpacing: 1.0),
              ),
            ),
            Expanded(child: Divider(color: _Ui.line(context))),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _BiometricButton(
              icon: Icons.face_rounded,
              label: 'Face ID',
              onTap: () => _handleBiometric('face_id'),
            ),
            const SizedBox(width: 12),
            _BiometricButton(
              icon: Icons.fingerprint_rounded,
              label: 'Touch ID',
              onTap: () => _handleBiometric('touch_id'),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Sign Up — pilule bordée, lien noir gras
        Semantics(
          button: true,
          label: l10n.t('login_create_account'),
          child: SizedBox(
            height: 54,
            child: OutlinedButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                context.push(AppRoutes.personalReg);
              },
              style: OutlinedButton.styleFrom(
                backgroundColor: _Ui.bg(context),
                side: BorderSide(color: _Ui.line(context)),
                shape: const StadiumBorder(),
              ),
              child: Text.rich(
                TextSpan(
                  text: '${l10n.t('login_new_user')} ',
                  style: TextStyle(fontSize: 14, color: _Ui.grey(context), fontWeight: FontWeight.w600),
                  children: [
                    TextSpan(
                      text: l10n.t('login_create_account'),
                      style: TextStyle(fontSize: 14, color: _Ui.text(context), fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── BANNIÈRE SÉCURITÉ (accent vert HUB) ──────────────────────────
  Widget _buildSecurityBanner(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kGreen.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kGreen.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _kGreen.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.verified_user_rounded, color: _kGreen, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.t('login_security_title'),
                  style: TextStyle(fontSize: 13, color: _Ui.text(context), fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.t('login_security_subtitle'),
                  style: TextStyle(fontSize: 11.5, color: _Ui.grey(context), height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// BIOMETRIC BUTTON — tuile soft HUB
// ════════════════════════════════════════════════════════════════════════════
class _BiometricButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _BiometricButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 92,
          height: 58,
          decoration: BoxDecoration(
            color: _Ui.soft(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _Ui.line(context)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: _Ui.text(context), size: 20),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: _Ui.grey(context)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// FORGOT PASSWORD DIALOG — neutre HUB (radius 20, pilule noire)
// ════════════════════════════════════════════════════════════════════════════
class _ForgotPasswordDialog extends StatefulWidget {
  final String prefillEmail;
  final Future<bool> Function(String) onSendReset;
  final int resetCooldown;
  final Future<void> Function({
    required String identifier,
    required bool success,
    String? failureReason,
  }) logAttempt;

  const _ForgotPasswordDialog({
    required this.prefillEmail,
    required this.onSendReset,
    required this.resetCooldown,
    required this.logAttempt,
  });

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  late final TextEditingController _emailC;
  final _otpC = TextEditingController();
  final _newPasswordC = TextEditingController();

  bool _isSending = false;
  bool _isOtpSent = false;
  String? _passwordError;

  @override
  void initState() {
    super.initState();
    _emailC = TextEditingController(text: widget.prefillEmail);
  }

  @override
  void dispose() {
    _emailC.dispose();
    _otpC.dispose();
    _newPasswordC.dispose();
    super.dispose();
  }

  void _showDialogError(String message) {
    if (!mounted) return;
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          const Icon(Icons.error_outline_rounded, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        ]),
        backgroundColor: _Ui.live,
        behavior: SnackBarBehavior.floating,
        shape: const StadiumBorder(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final canSend = !_isSending && widget.resetCooldown == 0;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: _Ui.bg(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _Ui.line(context)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _Ui.soft(context),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _isOtpSent ? Icons.vpn_key_rounded : Icons.lock_reset_rounded,
                      color: _Ui.text(context),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _isOtpSent
                          ? l10n.t('login_reset_new_password')
                          : l10n.t('login_forgot_password'),
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _Ui.text(context)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                _isOtpSent
                    ? '${l10n.t('login_reset_otp_sent_prefix')} ${_emailC.text}. '
                        '${l10n.t('login_reset_otp_sent_suffix')}'
                    : l10n.t('login_reset_instructions'),
                style: TextStyle(fontSize: 12, color: _Ui.grey(context), height: 1.4),
              ),
              const SizedBox(height: 20),

              if (!_isOtpSent)
                _PremiumField(
                  label: l10n.t('login_email_label'),
                  hint: l10n.t('login_email_hint'),
                  icon: Icons.email_outlined,
                  controller: _emailC,
                  keyboardType: TextInputType.emailAddress,
                  maxLength: _kMaxEmailLength,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.done,
                )
              else ...[
                _PremiumField(
                  label: l10n.t('login_otp_label'),
                  hint: '00000000',
                  icon: Icons.confirmation_number_outlined,
                  controller: _otpC,
                  keyboardType: TextInputType.number,
                  maxLength: _kMaxOtpLength,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  autofillHints: const [AutofillHints.oneTimeCode],
                ),
                const SizedBox(height: 16),
                _PremiumField(
                  label: l10n.t('login_new_password_label'),
                  hint: l10n.t('login_password_min_length'),
                  icon: Icons.lock_outline_rounded,
                  controller: _newPasswordC,
                  isPassword: true,
                  maxLength: _kMaxPasswordLength,
                  errorText: _passwordError,
                  autofillHints: const [AutofillHints.newPassword],
                ),
              ],
              const SizedBox(height: 24),

              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: _isSending ? null : () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        foregroundColor: _Ui.grey(context),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        l10n.t('common_cancel'),
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: _Ui.grey(context)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSending ? null : () => _handleSend(l10n),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _Ui.text(context),
                        foregroundColor: _Ui.bg(context),
                        disabledBackgroundColor: _Ui.soft(context),
                        disabledForegroundColor: _Ui.grey(context),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        _isSending
                            ? l10n.t('login_please_wait')
                            : (_isOtpSent
                                ? l10n.t('login_confirm')
                                : (!canSend && widget.resetCooldown > 0
                                    ? '${l10n.t('login_wait_prefix')} '
                                        '${widget.resetCooldown}'
                                        '${_tx(context, 'login_seconds_suffix')}'
                                    : l10n.t('login_send'))),
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: _isSending ? _Ui.bg(context) : _Ui.bg(context)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleSend(AppLocalizations l10n) async {
    if (!_isOtpSent) {
      final email = _LoginValidators.sanitize(
        _emailC.text.trim(),
        maxLength: _kMaxEmailLength,
      );
      if (!_LoginValidators.looksLikeEmail(email)) {
        _showDialogError(l10n.t('auth_error_invalid_email'));
        return;
      }
      setState(() => _isSending = true);
      HapticFeedback.mediumImpact();
      try {
        await widget.onSendReset(email);
      } finally {
        if (mounted) {
          setState(() {
            _isSending = false;
            _isOtpSent = true;
          });
        }
      }
      return;
    }

    final otp = _LoginValidators.sanitize(
      _otpC.text.trim(),
      maxLength: _kMaxOtpLength,
    );
    final newPass = _newPasswordC.text;

    if (!RegExp(r'^\d{8}$').hasMatch(otp)) {
      _showDialogError(_tx(context, 'login_error_empty_otp'));
      return;
    }
    if (newPass.length < _kMinPasswordLength) {
      HapticFeedback.lightImpact();
      setState(() => _passwordError =
          '${l10n.t('auth_error_password_too_short')} $_kMinPasswordLength');
      return;
    }
    if (!_LoginValidators.isSafePassword(newPass)) {
      setState(
          () => _passwordError = l10n.t('auth_error_password_invalid_chars'));
      return;
    }

    setState(() {
      _isSending = true;
      _passwordError = null;
    });
    HapticFeedback.mediumImpact();

    try {
      final res = await Supabase.instance.client.auth
          .verifyOTP(
            email: _emailC.text.trim(),
            token: otp,
            type: OtpType.recovery,
          )
          .timeout(_kNetTimeout);
      if (res.user != null) {
        await Supabase.instance.client.auth
            .updateUser(UserAttributes(password: newPass))
            .timeout(_kNetTimeout);
        await widget.logAttempt(
          identifier: _emailC.text.trim(),
          success: true,
          failureReason: 'password_reset_success',
        );
        if (!mounted) return;
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.t('login_password_updated'),
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ]),
            backgroundColor: _kGreen,
            behavior: SnackBarBehavior.floating,
            shape: const StadiumBorder(),
          ),
        );
      } else if (mounted) {
        setState(() => _isSending = false);
      }
    } catch (e) {
      debugPrint('[Login] ❌ Password reset error: $e');
      if (mounted) {
        _showDialogError(_translateAuthError(e, l10n));
        setState(() => _isSending = false);
      }
    }
  }
}
