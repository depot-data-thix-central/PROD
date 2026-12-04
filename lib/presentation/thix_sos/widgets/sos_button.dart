/// ============================================================================
/// THIX SOS — BOUTON SOS (charte institutionnelle claire)
/// Long-press 2 secondes + RATE LIMIT 30 min (double couche backend + frontend)
/// ----------------------------------------------------------------------------
/// ✅ Rate limit backend + frontend, countdown visible, UI bloquée
/// ✅ Throttling + mounted + lifecycle + validation (inchangés)
/// ✅ DESIGN : Rouge Marianne plein sur fond clair, ombre douce,
///    cooldown en callout orange (warningSoft), anneaux lisibles sur blanc
/// ✅ FIX : pulse relancé correctement après annulation d'appui
/// ============================================================================
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:thix_id/core/theme/thix_ds.dart';
import 'package:thix_id/l10n/app_localizations.dart';
import 'package:thix_id/services/sos_rate_limit_service.dart';

const Duration _kHoldDuration = Duration(milliseconds: 2000);
const Duration _kCallbackTimeout = Duration(seconds: 30);
const Duration _kThrottleDelay = Duration(seconds: 2);
const double _kMinSize = 80.0;
const double _kMaxSize = 240.0;

typedef SosTriggerCallback = Future<void> Function();

class _ButtonValidators {
  _ButtonValidators._();
  static double clampSize(double size) => size.clamp(_kMinSize, _kMaxSize);
}

class SosButton extends StatefulWidget {
  const SosButton({
    super.key,
    required this.onTriggered,
    this.size = 160,
    this.enabled = true,
    this.isLoading = false,
  });

  final SosTriggerCallback onTriggered;
  final double size;
  final bool enabled;
  final bool isLoading;

  @override
  State<SosButton> createState() => _SosButtonState();
}

class _SosButtonState extends State<SosButton>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _pulseController;
  late final AnimationController _holdController;
  Timer? _cooldownTimer;

  bool _holding = false;
  bool _triggered = false;
  DateTime? _lastTrigger;
  bool _isAppActive = true;

  // ── Rate limit state ──
  bool _rateLimited = false;
  String _cooldownLabel = '';
  DateTime? _retryAt;

  final _rateLimit = SosRateLimitService.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _holdController = AnimationController(
      vsync: this,
      duration: _kHoldDuration,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && _holding && !_triggered) {
          _onHoldComplete();
        }
      });

    _checkInitialCooldown();
    _updatePulseAnimation();
    debugPrint('[SosButton] 🚀 Initialized');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cooldownTimer?.cancel();
    _pulseController.dispose();
    _holdController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isAppActive = state == AppLifecycleState.resumed;
    _updatePulseAnimation();
    // Recheck cooldown au retour (expiration pendant le background)
    if (_isAppActive) _checkInitialCooldown();
  }

  @override
  void didUpdateWidget(SosButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled ||
        oldWidget.isLoading != widget.isLoading) {
      _updatePulseAnimation();
    }
  }

  // ── Rate limit : vérification initiale (délègue au timer unifié) ──
  Future<void> _checkInitialCooldown() async {
    final remaining = await _rateLimit.remainingCooldown();
    if (!mounted) return;

    if (remaining == Duration.zero) {
      if (_rateLimited) {
        _cooldownTimer?.cancel();
        _cooldownTimer = null;
        setState(() {
          _rateLimited = false;
          _cooldownLabel = '';
          _retryAt = null;
        });
        _updatePulseAnimation();
      }
      return;
    }

    setState(() {
      _rateLimited = true;
      _retryAt = DateTime.now().add(remaining);
      _cooldownLabel = _formatDuration(remaining);
    });
    _startCooldownTimer();
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  void _updatePulseAnimation() {
    final canPulse = widget.enabled &&
        !widget.isLoading &&
        _isAppActive &&
        !_holding &&
        !_rateLimited;
    if (canPulse) {
      if (!_pulseController.isAnimating) _pulseController.repeat(reverse: true);
    } else {
      _pulseController.stop();
    }
  }

  void _onPointerDown(PointerDownEvent _) {
    // ✅ BLOCAGE RATE LIMIT : feedback immédiat si cooldown actif
    if (_rateLimited) {
      HapticFeedback.heavyImpact();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.timer_rounded, color: Colors.white, size: 18),
                const SizedBox(width: ThixDS.s8),
                Expanded(
                  child: Text(
                    'SOS bloqué. Réessayez dans $_cooldownLabel',
                    style: ThixDS.body.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: ThixDS.warning,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(ThixDS.rSm)),
          ),
        );
      }
      return;
    }

    if (!widget.enabled || widget.isLoading || _triggered) {
      HapticFeedback.lightImpact();
      return;
    }
    HapticFeedback.lightImpact();
    setState(() => _holding = true);
    _pulseController.stop();
    _holdController.forward(from: 0);
  }

  // ✅ FIX : _holding passe à false AVANT _updatePulseAnimation,
  // sinon le pulse ne repartait jamais après un appui annulé.
  void _onPointerUp(PointerUpEvent _) {
    if (!_holding) return;
    setState(() => _holding = false);
    if (!_triggered) {
      _holdController.reverse();
      _updatePulseAnimation();
    }
  }

  void _onPointerCancel(PointerCancelEvent _) {
    if (!_holding) return;
    setState(() => _holding = false);
    _holdController.reverse();
    _updatePulseAnimation();
  }

  Future<void> _onHoldComplete() async {
    if (_triggered || _rateLimited) return;

    // 1) Throttling local (2s)
    final now = DateTime.now();
    if (_lastTrigger != null &&
        now.difference(_lastTrigger!) < _kThrottleDelay) {
      _holdController.reset();
      _updatePulseAnimation();
      return;
    }

    // 2) ✅ VÉRIFICATION BACKEND (source de vérité)
    final rateCheck = await _rateLimit.checkWithBackend();
    if (!mounted) return;

    if (!rateCheck.allowed) {
      // Backend refuse → mise à jour UI avec l'heure serveur
      _holdController.reset();
      setState(() {
        _rateLimited = true;
        _retryAt = rateCheck.retryAt;
        _cooldownLabel = rateCheck.formattedRemaining();
      });
      _startCooldownTimer();
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.shield_rounded, color: Colors.white, size: 18),
              const SizedBox(width: ThixDS.s8),
              Expanded(
                child: Text(
                  'Un SOS a été lancé récemment. Prochain possible dans ${rateCheck.formattedRemaining()}',
                  style: ThixDS.body.copyWith(
                      color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          backgroundColor: ThixDS.warning,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(ThixDS.rSm)),
        ),
      );
      _updatePulseAnimation();
      return;
    }

    // 3) Rate limit OK → on déclenche
    _lastTrigger = now;
    setState(() {
      _triggered = true;
      _holding = false;
    });
    HapticFeedback.heavyImpact();

    try {
      await widget.onTriggered().timeout(_kCallbackTimeout);

      // 4) ✅ SUCCESS : cache local + backend
      await _rateLimit.recordLocalTrigger();
      await _rateLimit.recordBackendTrigger();

      // 5) Cooldown UI
      if (mounted) {
        setState(() {
          _rateLimited = true;
          _retryAt = DateTime.now().add(const Duration(minutes: 30));
          _cooldownLabel = '30:00';
        });
        _startCooldownTimer();
      }
    } on TimeoutException {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.t('sos_trigger_timeout'),
                style: ThixDS.body.copyWith(color: Colors.white)),
            backgroundColor: ThixDS.danger,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(ThixDS.rSm)),
          ),
        );
      }
    } catch (e) {
      debugPrint('[SosButton] ❌ Trigger error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _triggered = false;
          _holdController.reset();
        });
        _updatePulseAnimation();
      }
    }
  }

  // ── Timer de countdown unifié (tick 1s) ──
  void _startCooldownTimer() {
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final now = DateTime.now();
      if (_retryAt == null || now.isAfter(_retryAt!)) {
        _cooldownTimer?.cancel();
        _cooldownTimer = null;
        setState(() {
          _rateLimited = false;
          _cooldownLabel = '';
          _retryAt = null;
        });
        HapticFeedback.mediumImpact();
        _updatePulseAnimation();
        debugPrint('[SosButton] ✓ Cooldown expired');
      } else {
        setState(() {
          _cooldownLabel = _formatDuration(_retryAt!.difference(now));
        });
      }
    });
    _updatePulseAnimation();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final size = _ButtonValidators.clampSize(widget.size);
    final blocked = _rateLimited || !widget.enabled || widget.isLoading;

    // ── États visuels (charte claire) ──
    // Rouge = actif / en transmission · Orange doux = cooldown · Gris = désactivé
    final bool redBody =
        !_rateLimited && (widget.enabled || widget.isLoading || _triggered);

    return Semantics(
      button: true,
      enabled: !blocked,
      label: _rateLimited
          ? 'SOS bloqué, réessayez dans $_cooldownLabel'
          : l10n.t('sos_button_label'),
      hint: l10n.t('sos_button_hint'),
      child: Tooltip(
        message: _rateLimited
            ? 'Cooldown: $_cooldownLabel'
            : l10n.t('sos_button_tooltip'),
        child: RepaintBoundary(
          child: Listener(
            onPointerDown: _onPointerDown,
            onPointerUp: _onPointerUp,
            onPointerCancel: _onPointerCancel,
            child: AnimatedBuilder(
              animation: Listenable.merge([_pulseController, _holdController]),
              builder: (context, child) {
                final pulse = 1.0 + (_pulseController.value * 0.035);
                final hold = _holdController.value;
                final scale = _holding ? 0.96 : (_triggered ? 0.92 : pulse);

                return Transform.scale(
                  scale: scale,
                  child: SizedBox(
                    width: size + 40,
                    height: size + 40,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // ── Anneaux décoratifs (pulse sobre sur fond clair) ──
                        if (!_holding &&
                            !widget.isLoading &&
                            !_rateLimited &&
                            widget.enabled) ...[
                          ExcludeSemantics(
                            child: Container(
                              width: size + 36,
                              height: size + 36,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: ThixDS.danger.withOpacity(
                                      0.10 + _pulseController.value * 0.10),
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                          ExcludeSemantics(
                            child: Container(
                              width: size + 18,
                              height: size + 18,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: ThixDS.danger.withOpacity(
                                      0.16 + _pulseController.value * 0.12),
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ],

                        // ── Progression du hold (anneau rouge plein) ──
                        if (_holding || hold > 0)
                          ExcludeSemantics(
                            child: SizedBox(
                              width: size + 12,
                              height: size + 12,
                              child: CircularProgressIndicator(
                                value: hold,
                                strokeWidth: 6,
                                backgroundColor: ThixDS.dangerSoft,
                                valueColor: const AlwaysStoppedAnimation(
                                    ThixDS.danger),
                              ),
                            ),
                          ),

                        // ── COOLDOWN : anneau orange + badge countdown ──
                        if (_rateLimited)
                          ExcludeSemantics(
                            child: SizedBox(
                              width: size + 12,
                              height: size + 12,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  SizedBox(
                                    width: size + 12,
                                    height: size + 12,
                                    child: CircularProgressIndicator(
                                      value: _retryAt == null
                                          ? 0
                                          : 1 -
                                              (_retryAt!
                                                          .difference(
                                                              DateTime.now())
                                                          .inSeconds /
                                                      const Duration(
                                                              minutes: 30)
                                                          .inSeconds)
                                                  .clamp(0.0, 1.0),
                                      strokeWidth: 4,
                                      backgroundColor: ThixDS.border,
                                      valueColor:
                                          const AlwaysStoppedAnimation(
                                              ThixDS.warning),
                                    ),
                                  ),
                                  Positioned(
                                    top: 4,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: ThixDS.s8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: ThixDS.warning,
                                        borderRadius: BorderRadius.circular(
                                            ThixDS.rXs),
                                      ),
                                      child: Text(
                                        _cooldownLabel,
                                        style: ThixDS.micro.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        // ── Bouton central ──
                        Container(
                          width: size,
                          height: size,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _rateLimited
                                ? ThixDS.warningSoft
                                : (redBody ? null : ThixDS.surfaceMuted),
                            gradient: redBody
                                ? const RadialGradient(
                                    colors: [
                                      ThixDS.dangerStrong, // Rouge Marianne
                                      ThixDS.danger,
                                    ],
                                  )
                                : null,
                            border: _rateLimited
                                ? Border.all(color: ThixDS.warning, width: 2)
                                : (!redBody
                                    ? Border.all(
                                        color: ThixDS.borderStrong, width: 1.5)
                                    : null),
                            boxShadow: [
                              BoxShadow(
                                color: _rateLimited
                                    ? ThixDS.warning.withOpacity(0.18)
                                    : redBody
                                        ? ThixDS.danger.withOpacity(0.30)
                                        : const Color(0x14101828),
                                blurRadius: _rateLimited ? 16 : 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: widget.isLoading || _triggered
                              ? Center(
                                  child: SizedBox(
                                    width: 36,
                                    height: 36,
                                    child: CircularProgressIndicator(
                                      // ✅ Spinner lisible quel que soit le fond
                                      color: redBody
                                          ? Colors.white
                                          : ThixDS.inkMuted,
                                      strokeWidth: 3,
                                    ),
                                  ),
                                )
                              : _rateLimited
                                  ? Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const Icon(Icons.timer_rounded,
                                              color: ThixDS.warning, size: 32),
                                          const SizedBox(height: ThixDS.s4),
                                          Text(
                                            _cooldownLabel,
                                            style: TextStyle(
                                              fontSize: size * 0.14,
                                              fontWeight: FontWeight.w900,
                                              color: ThixDS.warning,
                                              height: 1,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'COOLDOWN',
                                            style: TextStyle(
                                              fontSize: size * 0.055,
                                              fontWeight: FontWeight.w700,
                                              color: ThixDS.warning
                                                  .withOpacity(0.75),
                                              letterSpacing: 1.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          l10n.t('sos_button_text'),
                                          style: TextStyle(
                                            fontSize: size * 0.22,
                                            fontWeight: FontWeight.w900,
                                            color: redBody
                                                ? Colors.white
                                                : ThixDS.inkMuted,
                                            letterSpacing: 2,
                                            height: 1,
                                          ),
                                        ),
                                        const SizedBox(height: ThixDS.s6),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: ThixDS.s16),
                                          child: Text(
                                            l10n.t('sos_button_instruction'),
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: size * 0.055,
                                              fontWeight: FontWeight.w600,
                                              color: redBody
                                                  ? Colors.white
                                                      .withOpacity(0.85)
                                                  : ThixDS.inkMuted,
                                              height: 1.25,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
