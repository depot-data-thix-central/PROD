/// ============================================================================
/// THIX SOS — CHAMBRE DE CRISE (VICTIME) — Charte institutionnelle claire
/// ----------------------------------------------------------------------------
/// ✅ SÉCURISÉ : validation URL, permissions, timeouts, retry, i18n, semantics
/// ✅ UX : live Agora = action manuelle optionnelle ; échec = message persistant
///    orienté solution (Photo/Vidéo/Audio restent le système fiable)
/// ✅ FIX P0 : _toggleCamera ne court-circuite plus _startCamera (_camBusy)
/// ✅ DESIGN : header rouge plein (urgence), corps blanc, callouts DSFR
/// ============================================================================
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:thix_id/nav.dart';
import 'package:thix_id/models/chat/chat_conversation.dart';
import 'package:thix_id/core/theme/thix_ds.dart';
import 'package:thix_id/l10n/app_localizations.dart';
import 'package:thix_id/presentation/chat/providers/chat_providers.dart'
    show chatServiceProvider;
import '../services/sos_crisis_media_service.dart';
import '../services/sos_remote_capture_service.dart';
import '../services/sos_victim_capture_daemon.dart';
import '../services/sos_evidence_service.dart';
import '../models/sos_models.dart';
import '../providers/sos_providers.dart';
import 'sos_pin_page.dart';

// ============================================================================
// CONSTANTS
// ============================================================================
const Duration _kActionTimeout = Duration(seconds: 15);
const Duration _kMediaTimeout = Duration(seconds: 30);
const int _kMaxRetries = 1;
const Duration _kRetryDelay = Duration(milliseconds: 600);
const Duration _kQuickCooldown = Duration(seconds: 30);
const int _kMaxEvents = 30;

// ============================================================================
// VALIDATORS
// ============================================================================
class _CrisisValidators {
  _CrisisValidators._();

  static bool isValidId(String? id) {
    if (id == null || id.trim().isEmpty) return false;
    return id.trim().length >= 8;
  }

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

  static String sanitizeText(String? input, {int maxLength = 200}) {
    if (input == null) return '';
    var s = input
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '')
        .trim();
    return s.length > maxLength ? s.substring(0, maxLength) : s;
  }

  static String friendlyError(dynamic e, AppLocalizations l10n) {
    final msg = e.toString().toLowerCase();
    if (msg.contains('timeout')) return l10n.t('sos_error_timeout');
    if (msg.contains('permission')) return l10n.t('sos_error_permission');
    if (msg.contains('network') || msg.contains('socket')) {
      return l10n.t('sos_error_network');
    }
    return l10n.t('sos_error_generic');
  }
}

// ============================================================================
// HELPERS
// ============================================================================
Future<T> _crisisRetry<T>(
  Future<T> Function() fn, {
  required String label,
  Duration timeout = _kActionTimeout,
  int maxRetries = _kMaxRetries,
}) async {
  int attempt = 0;
  while (true) {
    try {
      return await fn().timeout(timeout);
    } on TimeoutException {
      attempt++;
      if (attempt > maxRetries) {
        debugPrint('[ChambreCrise] ❌ $label: timeout after $attempt');
        rethrow;
      }
      debugPrint('[ChambreCrise] ⏱️ $label timeout — retry $attempt/$maxRetries');
      await Future.delayed(_kRetryDelay);
    } catch (e) {
      attempt++;
      if (attempt > maxRetries) {
        debugPrint('[ChambreCrise] ❌ $label: $e');
        rethrow;
      }
      await Future.delayed(_kRetryDelay);
    }
  }
}

// ============================================================================
// PAGE
// ============================================================================
class ChambreCrisePage extends ConsumerStatefulWidget {
  const ChambreCrisePage({
    super.key,
    required this.incidentId,
    this.conversationId,
  });

  final String incidentId;
  final String? conversationId;

  @override
  ConsumerState<ChambreCrisePage> createState() => _ChambreCrisePageState();
}

class _ChambreCrisePageState extends ConsumerState<ChambreCrisePage>
    with WidgetsBindingObserver {
  Timer? _uiTimer;
  Duration _elapsed = Duration.zero;
  String? _resolvedConversationId;

  final Map<String, DateTime> _quickSentAt = {};
  bool _camOn = false;
  bool _camBusy = false;
  bool _camFailed = false;
  bool _clipBusy = false;
  bool _photoBusy = false;
  bool _videoBusy = false;
  bool _audioBusy = false;
  Timer? _audioTimer;
  Timer? _convPoll;
  final _evidence = SosEvidenceService();
  final _remoteCapture = SosRemoteCaptureService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _resolvedConversationId = widget.conversationId;

    if (!_CrisisValidators.isValidId(widget.incidentId)) {
      debugPrint('[ChambreCrise] ⚠️ incidentId invalide');
      return;
    }

    _uiTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final incident =
          ref.read(sosIncidentProvider(widget.incidentId)).valueOrNull;
      if (incident != null) {
        var d = DateTime.now().difference(incident.startedAt.toLocal());
        if (d.isNegative) d = Duration.zero;
        setState(() => _elapsed = d);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(sosHeartbeatControllerProvider.notifier)
          .start(widget.incidentId);
      _loadConversationId();
      _pollConversation();
      // Live Agora = action manuelle optionnelle (pas de démarrage auto).
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('[ChambreCrise] 🔄 lifecycle: ${state.name}');
    if (state == AppLifecycleState.resumed && _camOn && mounted) {
      _startCamera();
    }
  }

  @override
  void dispose() {
    _uiTimer?.cancel();
    _audioTimer?.cancel();
    _convPoll?.cancel();
    _evidence.disposeCamera();
    WidgetsBinding.instance.removeObserver(this);
    _remoteCapture.stop();
    SosVictimCaptureDaemon.instance.stop();
    SosCrisisMediaService.instance.leave();
    super.dispose();
  }

  Future<bool> _ensureCameraPermission() async {
    if (kIsWeb) return true;
    try {
      final status = await Permission.camera.status;
      if (status.isGranted) return true;
      final res = await Permission.camera.request();
      return res.isGranted;
    } catch (e) {
      debugPrint('[ChambreCrise] ⚠️ permission caméra: $e');
      return false;
    }
  }

  Future<void> _startCamera() async {
    if (_camOn || _camBusy) return;
    setState(() {
      _camBusy = true;
      _camFailed = false;
    });
    try {
      final hasPerm = await _ensureCameraPermission();
      if (!hasPerm) {
        if (mounted) {
          setState(() => _camFailed = true);
          _snack(AppLocalizations.of(context).t('sos_error_permission'));
        }
        return;
      }
      await _crisisRetry(
        () => SosCrisisMediaService.instance
            .startVictimBroadcast(widget.incidentId),
        label: 'startCamera',
        timeout: _kMediaTimeout,
      );
      if (mounted) setState(() => _camOn = true);
      debugPrint('[ChambreCrise] ✓ caméra LIVE');
    } catch (e) {
      debugPrint('[ChambreCrise] ❌ caméra: $e');
      if (mounted) {
        setState(() => _camFailed = true);
        _snack(AppLocalizations.of(context).t('sos_error_camera'));
      }
    } finally {
      if (mounted) setState(() => _camBusy = false);
    }
  }

  // ✅ FIX P0 : ne plus positionner _camBusy avant d'appeler _startCamera,
  // sinon _startCamera se court-circuitait → live jamais activable.
  Future<void> _toggleCamera() async {
    if (_camBusy) return;
    HapticFeedback.mediumImpact();

    if (_camOn) {
      setState(() => _camBusy = true);
      try {
        await _crisisRetry(
          () => SosCrisisMediaService.instance.leave(),
          label: 'stopCamera',
          timeout: _kMediaTimeout,
        );
        if (mounted) setState(() => _camOn = false);
      } catch (e) {
        if (!mounted) return;
        setState(() => _camFailed = true);
        _snack(_CrisisValidators.friendlyError(e, AppLocalizations.of(context)));
      } finally {
        if (mounted) setState(() => _camBusy = false);
      }
    } else {
      // _startCamera gère lui-même _camBusy et _camFailed
      await _startCamera();
    }
  }

  void _dismissCamFailedBanner() {
    if (!mounted) return;
    setState(() => _camFailed = false);
  }

  Future<void> _loadConversationId() async {
    try {
      if (_resolvedConversationId == null) {
        final incident = await _crisisRetry(
          () => ref
              .read(sosServiceProvider)
              .getIncidentById(widget.incidentId),
          label: 'getIncident',
        );
        _resolvedConversationId = incident?.chatConversationId;
      }
    } catch (e) {
      debugPrint('[ChambreCrise] ❌ loadConversationId: $e');
    }

    if (!mounted) return;
    _remoteCapture.listenAsVictim(
      incidentId: widget.incidentId,
      conversationId: _resolvedConversationId,
      onInfo: _snack,
      onError: (e) {
        if (!mounted) return;
        _snack(_CrisisValidators.friendlyError(e, AppLocalizations.of(context)));
      },
    );

    SosVictimCaptureDaemon.instance.start(
      incidentId: widget.incidentId,
      conversationId: _resolvedConversationId,
      onInfo: _snack,
    );
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(m, style: ThixDS.body.copyWith(color: Colors.white)),
        backgroundColor: ThixDS.ink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ThixDS.rSm)),
      ),
    );
  }

  Future<void> _launchClip10(SosIncident incident) async {
    if (_clipBusy) return;
    HapticFeedback.mediumImpact();
    setState(() => _clipBusy = true);
    final l10n = AppLocalizations.of(context);
    try {
      final conv = incident.chatConversationId ?? _resolvedConversationId;
      final e = await _crisisRetry(
        () => SosRemoteCaptureService.instance.runVictimClip10(
          incidentId: incident.id,
          conversationId: conv,
        ),
        label: 'clip10',
        timeout: _kMediaTimeout,
      );
      if (!mounted) return;
      _snack(
        e == null
            ? l10n.t('sos_clip_unavailable')
            : e.postedToChat
                ? l10n.t('sos_clip_sent')
                : l10n.t('sos_clip_pending'),
      );
    } catch (e) {
      if (!mounted) return;
      _snack(_CrisisValidators.friendlyError(e, l10n));
    } finally {
      if (mounted) setState(() => _clipBusy = false);
    }
  }

  void _pollConversation() {
    _convPoll?.cancel();
    var tries = 0;
    _convPoll = Timer.periodic(const Duration(seconds: 2), (t) async {
      tries++;
      if (tries > 15 || !mounted) {
        t.cancel();
        return;
      }
      if (_resolvedConversationId != null &&
          _resolvedConversationId!.isNotEmpty) {
        t.cancel();
        return;
      }
      try {
        final inc = await ref
            .read(sosServiceProvider)
            .getIncidentById(widget.incidentId);
        final id = inc?.chatConversationId;
        if (id != null && id.isNotEmpty && mounted) {
          setState(() => _resolvedConversationId = id);
          _remoteCapture.listenAsVictim(
            incidentId: widget.incidentId,
            conversationId: id,
            onInfo: _snack,
          );
          t.cancel();
        }
      } catch (_) {}
    });
  }

  String? _conv(SosIncident incident) =>
      incident.chatConversationId ?? _resolvedConversationId;

  Future<void> _sendPhoto(SosIncident incident) async {
    if (_photoBusy || _videoBusy || _audioBusy) return;
    setState(() => _photoBusy = true);
    HapticFeedback.mediumImpact();
    final l10n = AppLocalizations.of(context);
    try {
      final e = await SosCrisisMediaService.instance.withCameraReleased(
        () => _evidence.takePhoto(
          incident.id,
          conversationId: _conv(incident),
          source: 'victim',
        ),
      );
      if (!mounted) return;
      _snack(e == null
          ? l10n.t('sos_clip_unavailable')
          : (e.postedToChat
              ? l10n.t('sos_ev_photo_sent')
              : l10n.t('sos_ev_photo_captured')));
    } catch (e) {
      if (mounted) _snack(_CrisisValidators.friendlyError(e, l10n));
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  Future<void> _sendVideo60(SosIncident incident) async {
    if (_photoBusy || _videoBusy || _audioBusy) return;
    setState(() => _videoBusy = true);
    HapticFeedback.mediumImpact();
    final l10n = AppLocalizations.of(context);
    _snack(l10n.t('sos_clip_recording'));
    try {
      final e = await SosCrisisMediaService.instance.withCameraReleased(
        () => _evidence.recordVideo(
          incident.id,
          conversationId: _conv(incident),
          duration: const Duration(seconds: 60),
          source: 'victim',
        ),
      );
      if (!mounted) return;
      _snack(e == null
          ? l10n.t('sos_clip_unavailable')
          : (e.postedToChat
              ? l10n.t('sos_ev_video_sent')
              : l10n.t('sos_ev_video_captured')));
    } catch (e) {
      if (mounted) _snack(_CrisisValidators.friendlyError(e, l10n));
    } finally {
      if (mounted) setState(() => _videoBusy = false);
    }
  }

  Future<void> _toggleAudio20(SosIncident incident) async {
    if (_photoBusy || _videoBusy) return;
    final l10n = AppLocalizations.of(context);
    HapticFeedback.mediumImpact();

    if (_audioBusy) {
      _audioTimer?.cancel();
      try {
        final e = await _evidence.stopAudio(
          incident.id,
          conversationId: _conv(incident),
          source: 'victim',
        );
        if (!mounted) return;
        setState(() => _audioBusy = false);
        _snack(e == null
            ? l10n.t('sos_clip_unavailable')
            : (e.postedToChat
                ? l10n.t('sos_ev_audio_sent')
                : l10n.t('sos_ev_audio_captured')));
      } catch (e) {
        if (mounted) {
          setState(() => _audioBusy = false);
          _snack(_CrisisValidators.friendlyError(e, l10n));
        }
      }
      return;
    }

    try {
      await _evidence.startAudio();
      if (!mounted) return;
      setState(() => _audioBusy = true);
      _snack(l10n.t('sos_ev_mic_on'));
      _audioTimer?.cancel();
      _audioTimer = Timer(const Duration(minutes: 20), () {
        if (mounted && _audioBusy) _toggleAudio20(incident);
      });
    } catch (e) {
      if (mounted) _snack(_CrisisValidators.friendlyError(e, l10n));
    }
  }

  String get _elapsedLabel {
    final h = _elapsed.inHours.toString().padLeft(2, '0');
    final m = (_elapsed.inMinutes % 60).toString().padLeft(2, '0');
    final s = (_elapsed.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  Future<void> _openChat(SosIncident incident) async {
    final l10n = AppLocalizations.of(context);
    final convId = incident.chatConversationId ?? _resolvedConversationId;
    if (convId == null || convId.isEmpty) {
      _snack(l10n.t('sos_chat_not_ready'));
      return;
    }

    ChatConversation? conversation;
    try {
      conversation = await _crisisRetry(
        () => ref.read(chatServiceProvider).getConversation(convId),
        label: 'getConversation',
      );
    } catch (e) {
      debugPrint('[ChambreCrise] ⚠️ getConversation: $e');
    }

    conversation ??= ChatConversation(
      id: convId,
      isGroup: true,
      groupName: 'THIX CHAT ${incident.publicId}',
      participantIds: const [],
      updatedAt: DateTime.now(),
    );

    if (!mounted) return;
    context.push(
      AppRoutes.chatDetail(convId),
      extra: conversation,
    );
  }

  Future<void> _callContact(SosContact contact) async {
    final l10n = AppLocalizations.of(context);
    HapticFeedback.mediumImpact();
    final userId =
        await ref.read(sosServiceProvider).resolveContactUserId(contact);
    if (!mounted) return;
    if (userId == null) {
      _snack(l10n.t('sos_no_thix_account'));
      return;
    }
    _snack(l10n.t('sos_calling'));
  }

  Future<void> _sendQuickMessage(SosIncident incident, String text) async {
    final lastSent = _quickSentAt[text];
    if (lastSent != null &&
        DateTime.now().difference(lastSent) < _kQuickCooldown) {
      return;
    }
    setState(() => _quickSentAt[text] = DateTime.now());
    HapticFeedback.lightImpact();

    final convId = incident.chatConversationId ?? _resolvedConversationId;

    try {
      await ref.read(sosServiceProvider).logEventPublic(
            incident.id,
            'QUICK_MESSAGE',
            {'text': text},
          );
    } catch (e) {
      debugPrint('[ChambreCrise] ❌ logEvent: $e');
    }

    if (convId != null && convId.isNotEmpty) {
      try {
        await _crisisRetry(
          () => ref.read(chatServiceProvider).sendMessage(
                conversationId: convId,
                content: text,
              ),
          label: 'quickMsg',
        );
      } catch (e) {
        debugPrint('[ChambreCrise] ❌ quickMsg chat: $e');
      }
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text(text, style: ThixDS.body.copyWith(color: Colors.white)),
        backgroundColor: ThixDS.ink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ThixDS.rSm)),
      ),
    );
  }

  void _endSos() {
    HapticFeedback.mediumImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SosPinPage(
          incidentId: widget.incidentId,
          mode: SosPinMode.resolve,
        ),
      ),
    );
  }

  void _cancelSos() {
    HapticFeedback.mediumImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SosPinPage(
          incidentId: widget.incidentId,
          mode: SosPinMode.cancel,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final incidentAsync = ref.watch(sosIncidentProvider(widget.incidentId));
    final eventsAsync = ref.watch(sosEventsProvider(widget.incidentId));
    final contactsAsync = ref.watch(sosContactsProvider);

    return Scaffold(
      backgroundColor: ThixDS.bg,
      body: SafeArea(
        child: incidentAsync.when(
          loading: () => const _SkeletonLoader(),
          error: (e, _) => _ErrorState(
            message: _CrisisValidators.friendlyError(e, l10n),
            onRetry: () =>
                ref.invalidate(sosIncidentProvider(widget.incidentId)),
          ),
          data: (incident) {
            if (incident == null) {
              return _ErrorState(
                message: l10n.t('sos_incident_not_found'),
                onRetry: () =>
                    ref.invalidate(sosIncidentProvider(widget.incidentId)),
              );
            }

            final circleContacts = contactsAsync.maybeWhen(
              data: (all) => all
                  .where((c) => c.circle == incident.activeCircle)
                  .toList(),
              orElse: () => <SosContact>[],
            );

            return Column(
              children: [
                _Header(
                  publicId: incident.publicId,
                  elapsed: _elapsedLabel,
                  status: incident.status,
                  onBack: () => Navigator.pop(context),
                  onEnd: _endSos,
                  camOn: _camOn,
                  onToggleCam: _toggleCamera,
                ),
                Expanded(
                  child: RefreshIndicator(
                    color: ThixDS.danger,
                    backgroundColor: ThixDS.surface,
                    onRefresh: () async {
                      ref.invalidate(sosIncidentProvider(widget.incidentId));
                      ref.invalidate(sosEventsProvider(widget.incidentId));
                      ref.invalidate(sosContactsProvider);
                    },
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                          ThixDS.s16, ThixDS.s16, ThixDS.s16, ThixDS.s32),
                      children: [
                        _StatusStrip(incident: incident, camOn: _camOn),
                        const SizedBox(height: ThixDS.s16),
                        _LiveVideoOptInCard(
                          camOn: _camOn,
                          camBusy: _camBusy,
                          camFailed: _camFailed,
                          onActivate: _toggleCamera,
                          onDismissFailure: _dismissCamFailedBanner,
                        ),
                        const SizedBox(height: ThixDS.s16),
                        _section(l10n.t('sos_section_location')),
                        const SizedBox(height: ThixDS.s8),
                        _LiveMapCard(incident: incident),
                        const SizedBox(height: ThixDS.s20),
                        _section(
                            '${l10n.t('sos_section_rescuers')} — ${l10n.t('sos_circle')} ${incident.activeCircle}'),
                        const SizedBox(height: ThixDS.s8),
                        if (circleContacts.isEmpty)
                          _EmptyBox(l10n.t('sos_no_rescuers_circle'))
                        else
                          ...circleContacts.map(
                            (c) => _ResponderTile(
                              contact: c,
                              onCall: () => _callContact(c),
                            ),
                          ),
                        const SizedBox(height: ThixDS.s20),
                        _section(l10n.t('sos_section_communication')),
                        const SizedBox(height: ThixDS.s8),
                        Row(
                          children: [
                            Expanded(
                              child: _ComButton(
                                icon: Icons.photo_camera_rounded,
                                label: _photoBusy ? '…' : l10n.t('sos_photo'),
                                color: ThixDS.primary,
                                background: ThixDS.primarySoft,
                                onTap: _photoBusy
                                    ? () {}
                                    : () => _sendPhoto(incident),
                              ),
                            ),
                            const SizedBox(width: ThixDS.s8),
                            Expanded(
                              child: _ComButton(
                                icon: Icons.videocam_rounded,
                                label: _videoBusy
                                    ? l10n.t('sos_clip_busy')
                                    : l10n.t('sos_video_60'),
                                color: ThixDS.warning,
                                background: ThixDS.warningSoft,
                                onTap: _videoBusy
                                    ? () {}
                                    : () => _sendVideo60(incident),
                              ),
                            ),
                            const SizedBox(width: ThixDS.s8),
                            Expanded(
                              child: _ComButton(
                                icon: _audioBusy
                                    ? Icons.stop_rounded
                                    : Icons.mic_rounded,
                                label: _audioBusy
                                    ? l10n.t('sos_audio_stop')
                                    : l10n.t('sos_audio_20'),
                                color: _audioBusy
                                    ? ThixDS.danger
                                    : ThixDS.success,
                                background: _audioBusy
                                    ? ThixDS.dangerSoft
                                    : ThixDS.successSoft,
                                onTap: () => _toggleAudio20(incident),
                              ),
                            ),
                            const SizedBox(width: ThixDS.s8),
                            Expanded(
                              child: _ComButton(
                                icon: Icons.chat_bubble_outline_rounded,
                                label: l10n.t('sos_chat'),
                                color: ThixDS.info,
                                background: ThixDS.infoSoft,
                                onTap: () => _openChat(incident),
                              ),
                            ),
                          ],
                        ),
                        if (_clipBusy) ...[
                          const SizedBox(height: ThixDS.s8),
                          Text(
                            l10n.t('sos_clip_recording'),
                            style: ThixDS.caption
                                .copyWith(color: ThixDS.inkMuted),
                          ),
                        ],
                        const SizedBox(height: ThixDS.s20),
                        _section(l10n.t('sos_section_quick')),
                        const SizedBox(height: ThixDS.s8),
                        Wrap(
                          spacing: ThixDS.s8,
                          runSpacing: ThixDS.s8,
                          children: [
                            for (final msg in _quickMessages(l10n))
                              _QuickMsg(
                                label: msg,
                                sent: _quickSentAt[msg] != null &&
                                    DateTime.now()
                                            .difference(_quickSentAt[msg]!) <
                                        _kQuickCooldown,
                                onTap: () => _sendQuickMessage(incident, msg),
                              ),
                          ],
                        ),
                        const SizedBox(height: ThixDS.s20),
                        _section(l10n.t('sos_section_system')),
                        const SizedBox(height: ThixDS.s8),
                        _SystemRow(incident: incident),
                        const SizedBox(height: ThixDS.s20),
                        _section(l10n.t('sos_section_events')),
                        const SizedBox(height: ThixDS.s8),
                        eventsAsync.when(
                          loading: () => const _SkeletonLoader(compact: true),
                          error: (_, __) =>
                              _EmptyBox(l10n.t('sos_events_error')),
                          data: (events) {
                            if (events.isEmpty) {
                              return _EmptyBox(l10n.t('sos_no_events'));
                            }
                            return Container(
                              padding: const EdgeInsets.all(ThixDS.s12),
                              decoration: BoxDecoration(
                                color: ThixDS.surface,
                                borderRadius:
                                    BorderRadius.circular(ThixDS.rSm),
                                border: Border.all(color: ThixDS.border),
                              ),
                              child: Column(
                                children: events
                                    .take(_kMaxEvents)
                                    .map((e) => _EventTile(event: e))
                                    .toList(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: ThixDS.s24),
                        Semantics(
                          button: true,
                          label: l10n.t('sos_cancel_sos'),
                          child: Material(
                            color: ThixDS.surface,
                            borderRadius: BorderRadius.circular(ThixDS.rMd),
                            child: InkWell(
                              onTap: _cancelSos,
                              borderRadius: BorderRadius.circular(ThixDS.rMd),
                              child: Container(
                                width: double.infinity,
                                padding: ThixDS.cardPadding,
                                decoration: BoxDecoration(
                                  borderRadius:
                                      BorderRadius.circular(ThixDS.rMd),
                                  border: Border.all(
                                      color: ThixDS.dangerBorder),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.lock_outline_rounded,
                                        color: ThixDS.danger),
                                    const SizedBox(width: ThixDS.s12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            l10n.t('sos_cancel_sos'),
                                            style: ThixDS.body.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: ThixDS.danger,
                                            ),
                                          ),
                                          Text(
                                            l10n.t('sos_pin_required'),
                                            style: ThixDS.caption.copyWith(
                                                color: ThixDS.inkMuted),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<String> _quickMessages(AppLocalizations l10n) => [
        l10n.t('sos_qm_help'),
        l10n.t('sos_qm_silent'),
        l10n.t('sos_qm_here'),
        l10n.t('sos_qm_injured'),
        l10n.t('sos_qm_followed'),
        l10n.t('sos_qm_locked'),
        l10n.t('sos_qm_call'),
        l10n.t('sos_qm_ok'),
      ];

  Widget _section(String title) {
    return Text(
      title,
      style: ThixDS.label.copyWith(
        fontWeight: FontWeight.w700,
        color: ThixDS.inkMuted,
        letterSpacing: 0.3,
      ),
    );
  }
}

// ============================================================================
// CARTE D'ACTIVATION VIDÉO LIVE (OPTIONNELLE) — 3 états + échec persistant
// ============================================================================
class _LiveVideoOptInCard extends StatelessWidget {
  const _LiveVideoOptInCard({
    required this.camOn,
    required this.camBusy,
    required this.camFailed,
    required this.onActivate,
    required this.onDismissFailure,
  });

  final bool camOn;
  final bool camBusy;
  final bool camFailed;
  final VoidCallback onActivate;
  final VoidCallback onDismissFailure;

  @override
  Widget build(BuildContext context) {
    if (camOn) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);

    // ── Échec : callout orange persistant, orienté solution ──
    if (camFailed) {
      return Container(
        width: double.infinity,
        padding: ThixDS.cardPadding,
        decoration: BoxDecoration(
          color: ThixDS.warningSoft,
          borderRadius: BorderRadius.circular(ThixDS.rMd),
          border:
              Border.all(color: ThixDS.warning.withOpacity(0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.videocam_off_outlined,
                    color: ThixDS.warning, size: 20),
                const SizedBox(width: ThixDS.s8),
                Expanded(
                  child: Text(
                    l10n.t('sos_live_video_unavailable_title'),
                    style: ThixDS.body
                        .copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                Semantics(
                  button: true,
                  label: l10n.t('common_close'),
                  child: InkWell(
                    onTap: onDismissFailure,
                    borderRadius: BorderRadius.circular(ThixDS.rFull),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(Icons.close_rounded,
                          size: 18, color: ThixDS.inkMuted),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: ThixDS.s8),
            Text(
              l10n.t('sos_live_video_unavailable_hint'),
              style: ThixDS.bodySmall.copyWith(
                color: ThixDS.inkSoft,
                height: 1.4,
              ),
            ),
            const SizedBox(height: ThixDS.s12),
            Semantics(
              button: true,
              label: l10n.t('sos_live_video_retry'),
              child: OutlinedButton.icon(
                onPressed: camBusy
                    ? null
                    : () {
                        HapticFeedback.lightImpact();
                        onActivate();
                      },
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(l10n.t('sos_live_video_retry')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: ThixDS.warning,
                  side: BorderSide(
                      color: ThixDS.warning.withOpacity(0.5)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(ThixDS.rSm)),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // ── Proposition neutre d'activation (optionnel) ──
    return Container(
      width: double.infinity,
      padding: ThixDS.cardPadding,
      decoration: BoxDecoration(
        color: ThixDS.surface,
        borderRadius: BorderRadius.circular(ThixDS.rMd),
        border: Border.all(color: ThixDS.border),
        boxShadow: ThixDS.shadowSm,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: ThixDS.infoSoft,
              borderRadius: BorderRadius.circular(ThixDS.rSm),
            ),
            child: Icon(
              camBusy ? Icons.sync_rounded : Icons.videocam_outlined,
              color: ThixDS.info,
              size: 20,
            ),
          ),
          const SizedBox(width: ThixDS.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.t('sos_live_video_optional_title'),
                  style: ThixDS.body
                      .copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  camBusy
                      ? l10n.t('sos_live_video_connecting')
                      : l10n.t('sos_live_video_optional_hint'),
                  style: ThixDS.caption
                      .copyWith(color: ThixDS.inkMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: ThixDS.s8),
          if (camBusy)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: ThixDS.info),
            )
          else
            Semantics(
              button: true,
              label: l10n.t('sos_live_video_activate'),
              child: ElevatedButton(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  onActivate();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: ThixDS.info,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(ThixDS.rSm)),
                ),
                child: Text(
                  l10n.t('sos_live_video_activate'),
                  style: ThixDS.label.copyWith(
                      color: Colors.white, fontSize: 12.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================================
// HEADER — bandeau rouge plein (contexte d'urgence)
// ============================================================================
class _Header extends StatelessWidget {
  const _Header({
    required this.publicId,
    required this.elapsed,
    required this.status,
    required this.onBack,
    required this.onEnd,
    this.camOn = false,
    this.onToggleCam,
  });

  final String publicId;
  final String elapsed;
  final SosStatus status;
  final VoidCallback onBack;
  final VoidCallback onEnd;
  final bool camOn;
  final VoidCallback? onToggleCam;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return RepaintBoundary(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(4, 4, 8, 12),
        color: ThixDS.danger,
        child: Column(
          children: [
            Row(
              children: [
                Semantics(
                  button: true,
                  label: l10n.t('common_back'),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back_rounded,
                        color: Colors.white),
                    onPressed: onBack,
                  ),
                ),
                Expanded(
                  child: Text(
                    l10n.t('sos_crisis_room'),
                    textAlign: TextAlign.center,
                    style: ThixDS.title.copyWith(color: Colors.white),
                  ),
                ),
                Semantics(
                  button: true,
                  label: l10n.t('sos_end'),
                  child: TextButton(
                    onPressed: onEnd,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.white.withOpacity(0.15),
                      padding: const EdgeInsets.symmetric(
                          horizontal: ThixDS.s12, vertical: 6),
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(ThixDS.rSm)),
                      textStyle: ThixDS.label
                          .copyWith(fontWeight: FontWeight.w700),
                    ),
                    child: Text(l10n.t('sos_end')),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  publicId,
                  style: ThixDS.body.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withOpacity(0.85),
                  ),
                ),
                const SizedBox(width: ThixDS.s16),
                Icon(Icons.timer_outlined,
                    size: 16, color: Colors.white.withOpacity(0.7)),
                const SizedBox(width: 4),
                Text(
                  elapsed,
                  style: ThixDS.body.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: ThixDS.s12),
                Semantics(
                  button: true,
                  label:
                      camOn ? l10n.t('sos_cam_off') : l10n.t('sos_cam_on'),
                  child: InkWell(
                    onTap: onToggleCam,
                    borderRadius: BorderRadius.circular(ThixDS.rXs),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Row(
                        children: [
                          Icon(
                            camOn
                                ? Icons.videocam_rounded
                                : Icons.videocam_off_rounded,
                            size: 16,
                            color: camOn
                                ? Colors.white
                                : Colors.white.withOpacity(0.7),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            camOn ? 'LIVE' : 'CAM',
                            style: ThixDS.caption.copyWith(
                              fontWeight: FontWeight.w700,
                              color: camOn
                                  ? Colors.white
                                  : Colors.white.withOpacity(0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              status.labelFr.toUpperCase(),
              style: ThixDS.micro.copyWith(
                color: Colors.white.withOpacity(0.85),
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// STATUS STRIP
// ============================================================================
class _StatusStrip extends StatelessWidget {
  const _StatusStrip({required this.incident, this.camOn = false});
  final SosIncident incident;
  final bool camOn;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        _chip(
          Icons.location_on_rounded,
          l10n.t('sos_status_location'),
          incident.hasLocation
              ? l10n.t('sos_status_active')
              : l10n.t('sos_status_waiting'),
          incident.hasLocation,
        ),
        const SizedBox(width: ThixDS.s8),
        _chip(Icons.favorite_rounded, 'Heartbeat',
            l10n.t('sos_status_active'), true),
        const SizedBox(width: ThixDS.s8),
        _chip(
          Icons.videocam_rounded,
          l10n.t('sos_status_camera'),
          camOn ? 'LIVE' : 'OFF',
          camOn,
        ),
      ],
    );
  }

  Widget _chip(IconData icon, String label, String value, bool on) {
    final color = on ? ThixDS.success : ThixDS.inkMuted;
    return Expanded(
      child: Container(
        padding:
            const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: ThixDS.surface,
          borderRadius: BorderRadius.circular(ThixDS.rSm),
          border: Border.all(color: ThixDS.border),
        ),
        child: Column(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(height: 4),
            Text(label,
                style:
                    ThixDS.micro.copyWith(color: ThixDS.inkMuted)),
            Text(
              value,
              style: ThixDS.micro.copyWith(
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// LIVE MAP CARD
// ============================================================================
class _LiveMapCard extends StatelessWidget {
  const _LiveMapCard({required this.incident});
  final SosIncident incident;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasPos = incident.hasLocation &&
        incident.lastLat != null &&
        incident.lastLng != null;

    final lat = incident.lastLat ?? -6.80381;
    final lng = incident.lastLng ?? 39.26000;

    return Container(
      height: 220,
      width: double.infinity,
      decoration: BoxDecoration(
        color: ThixDS.surfaceMuted,
        borderRadius: BorderRadius.circular(ThixDS.rMd),
        border: Border.all(color: ThixDS.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.location_off_rounded,
                    color: ThixDS.inkMuted, size: 48),
                const SizedBox(height: ThixDS.s8),
                Text(
                  l10n.t('sos_map_disabled'),
                  textAlign: TextAlign.center,
                  style: ThixDS.caption
                      .copyWith(color: ThixDS.inkMuted),
                ),
              ],
            ),
          ),
          if (hasPos)
            Positioned(
              left: 12,
              top: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: ThixDS.surface.withOpacity(0.95),
                  borderRadius: BorderRadius.circular(ThixDS.rSm),
                  border: Border.all(color: ThixDS.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.t('sos_current_position'),
                      style: ThixDS.caption.copyWith(
                        fontWeight: FontWeight.w600,
                        color: ThixDS.inkMuted,
                      ),
                    ),
                    Text(
                      '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
                      style: ThixDS.label.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [
                          FontFeature.tabularFigures()
                        ],
                      ),
                    ),
                    if (incident.lastLocationAt != null)
                      Text(
                        'MAJ ${_fmt(incident.lastLocationAt!)}',
                        style: ThixDS.micro
                            .copyWith(color: ThixDS.inkMuted),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _fmt(DateTime d) {
    final l = d.toLocal();
    return '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}:${l.second.toString().padLeft(2, '0')}';
  }
}

// ============================================================================
// RESPONDER TILE — URL validée + initiale safe
// ============================================================================
class _ResponderTile extends StatelessWidget {
  const _ResponderTile({required this.contact, required this.onCall});
  final SosContact contact;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final validPhoto = _CrisisValidators.isValidUrl(contact.photoUrl);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(ThixDS.s12),
      decoration: BoxDecoration(
        color: ThixDS.surface,
        borderRadius: BorderRadius.circular(ThixDS.rSm),
        border: Border.all(color: ThixDS.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: ThixDS.primarySoft,
            backgroundImage:
                validPhoto ? NetworkImage(contact.photoUrl!) : null,
            child: !validPhoto
                ? Text(
                    _CrisisValidators.safeInitial(contact.name),
                    style: ThixDS.body.copyWith(
                        color: ThixDS.primary,
                        fontWeight: FontWeight.w700),
                  )
                : null,
          ),
          const SizedBox(width: ThixDS.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _CrisisValidators.sanitizeText(contact.name,
                      maxLength: 60),
                  style: ThixDS.body
                      .copyWith(fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  contact.thixId ??
                      (contact.available
                          ? l10n.t('sos_available')
                          : l10n.t('sos_unavailable')),
                  style: ThixDS.caption.copyWith(
                    color: contact.available
                        ? ThixDS.success
                        : ThixDS.inkMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: '${l10n.t('sos_call')} ${contact.name}',
            child: Material(
              color: ThixDS.successSoft,
              borderRadius: BorderRadius.circular(ThixDS.rSm),
              child: InkWell(
                onTap: onCall,
                borderRadius: BorderRadius.circular(ThixDS.rSm),
                child: const SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(Icons.phone_rounded,
                      color: ThixDS.success, size: 20),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// COM BUTTON — icône tonale + label
// ============================================================================
class _ComButton extends StatelessWidget {
  const _ComButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: ThixDS.surface,
        borderRadius: BorderRadius.circular(ThixDS.rSm),
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          borderRadius: BorderRadius.circular(ThixDS.rSm),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: ThixDS.s12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(ThixDS.rSm),
              border: Border.all(color: ThixDS.border),
            ),
            child: Column(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(ThixDS.rSm),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                const SizedBox(height: 6),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: ThixDS.caption
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// QUICK MSG — chip avec état "envoyé"
// ============================================================================
class _QuickMsg extends StatelessWidget {
  const _QuickMsg({
    required this.label,
    required this.onTap,
    this.sent = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool sent;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      enabled: !sent,
      child: Material(
        color: sent ? ThixDS.successSoft : ThixDS.surface,
        borderRadius: BorderRadius.circular(ThixDS.rSm),
        child: InkWell(
          onTap: sent ? null : onTap,
          borderRadius: BorderRadius.circular(ThixDS.rSm),
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: ThixDS.s12, vertical: ThixDS.s8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(ThixDS.rSm),
              border: Border.all(
                color: sent
                    ? ThixDS.success.withOpacity(0.4)
                    : ThixDS.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (sent) ...[
                  const Icon(Icons.check_rounded,
                      size: 14, color: ThixDS.success),
                  const SizedBox(width: 4),
                ],
                Text(
                  label,
                  style: ThixDS.caption.copyWith(
                    fontWeight: FontWeight.w600,
                    color: sent ? ThixDS.success : ThixDS.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// SYSTEM ROW
// ============================================================================
class _SystemRow extends StatelessWidget {
  const _SystemRow({required this.incident});
  final SosIncident incident;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(ThixDS.s16),
      decoration: BoxDecoration(
        color: ThixDS.surface,
        borderRadius: BorderRadius.circular(ThixDS.rSm),
        border: Border.all(color: ThixDS.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.favorite_rounded,
              color: ThixDS.danger, size: 18),
          const SizedBox(width: ThixDS.s8),
          Text('HEARTBEAT',
              style:
                  ThixDS.label.copyWith(fontWeight: FontWeight.w700)),
          const Spacer(),
          if (incident.batteryPct != null) ...[
            Icon(
              Icons.battery_std_rounded,
              size: 16,
              color: incident.batteryPct! < 20
                  ? ThixDS.danger
                  : ThixDS.success,
            ),
            const SizedBox(width: 4),
            Text('${incident.batteryPct}%', style: ThixDS.body),
          ] else
            Text(
              '${l10n.t('sos_circle')} ${incident.activeCircle}',
              style: ThixDS.bodySmall
                  .copyWith(color: ThixDS.inkMuted),
            ),
        ],
      ),
    );
  }
}

// ============================================================================
// EVENT TILE — payloads sanitizés, chiffres tabulaires
// ============================================================================
class _EventTile extends StatelessWidget {
  const _EventTile({required this.event});
  final SosEvent event;

  String _label(AppLocalizations l10n) {
    final p = event.payload;
    final text = _CrisisValidators.sanitizeText(p?['text']?.toString());
    switch (event.type) {
      case 'CMD_INSTRUCT':
        return '📢 ${l10n.t('sos_ev_instruct')}: ${text.isNotEmpty ? text : l10n.t('sos_ev_instruction')}';
      case 'CMD_CAPTURE_PHOTO':
        return '📸 ${l10n.t('sos_ev_photo_requested')}';
      case 'CMD_CAPTURE_VIDEO':
        return '🎥 ${l10n.t('sos_ev_video_requested')} ${p?['seconds'] ?? 10}s';
      case 'CMD_CAPTURE_CLIP_10':
        return '🎥 ${l10n.t('sos_ev_clip_requested')}';
      case 'CMD_CAPTURE_AUDIO_START':
        return '🎤 ${l10n.t('sos_ev_mic_on')}';
      case 'CMD_CAPTURE_AUDIO_STOP':
        return '🎤 ${l10n.t('sos_ev_mic_off')}';
      case 'CMD_SURVEILLANCE_ON':
        return '🛰️ ${l10n.t('sos_ev_surveillance_on')}';
      case 'CMD_SURVEILLANCE_OFF':
        return '🛰️ ${l10n.t('sos_ev_surveillance_off')}';
      case 'EVIDENCE_PHOTO':
        return p?['posted_to_chat'] == true
            ? '📸 ${l10n.t('sos_ev_photo_sent')}'
            : '📸 ${l10n.t('sos_ev_photo_captured')}';
      case 'EVIDENCE_VIDEO':
        return p?['posted_to_chat'] == true
            ? '🎥 ${l10n.t('sos_ev_video_sent')}'
            : '🎥 ${l10n.t('sos_ev_video_captured')}';
      case 'EVIDENCE_AUDIO':
        return p?['posted_to_chat'] == true
            ? '🎤 ${l10n.t('sos_ev_audio_sent')}'
            : '🎤 ${l10n.t('sos_ev_audio_captured')}';
      case 'EVIDENCE_FAILED':
        return '⚠️ ${l10n.t('sos_ev_capture_failed')}';
      case 'QUICK_MESSAGE':
        return text.isNotEmpty ? text : event.type;
      case 'RESCUE_JOINED_CRISIS_ROOM':
        return '🛟 ${l10n.t('sos_ev_rescue_joined')}';
      case 'SOS_CREATED':
        return l10n.t('sos_ev_created');
      case 'SOS_STARTED':
        return l10n.t('sos_ev_started');
      default:
        return _CrisisValidators.sanitizeText(event.type, maxLength: 60);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = event.createdAt.toLocal();
    final time =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:${t.second.toString().padLeft(2, '0')}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 52,
            child: Text(
              time,
              style: ThixDS.caption.copyWith(
                color: ThixDS.inkMuted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(top: 4, right: 10),
            decoration: const BoxDecoration(
              color: ThixDS.danger,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Text(
              _label(l10n),
              style:
                  ThixDS.label.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// EMPTY BOX
// ============================================================================
class _EmptyBox extends StatelessWidget {
  const _EmptyBox(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: ThixDS.cardPadding,
      decoration: BoxDecoration(
        color: ThixDS.surface,
        borderRadius: BorderRadius.circular(ThixDS.rSm),
        border: Border.all(color: ThixDS.border),
      ),
      child: Text(text,
          style: ThixDS.bodySmall.copyWith(color: ThixDS.inkMuted)),
    );
  }
}

// ============================================================================
// SKELETON LOADER
// ============================================================================
class _SkeletonLoader extends StatefulWidget {
  const _SkeletonLoader({this.compact = false});
  final bool compact;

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

  @override
  Widget build(BuildContext context) {
    if (widget.compact) {
      return Padding(
        padding: const EdgeInsets.all(ThixDS.s16),
        child: Column(
          children: [
            _box(16),
            const SizedBox(height: 8),
            _box(16),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(ThixDS.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _box(64),
          const SizedBox(height: 16),
          _box(24, 140),
          const SizedBox(height: 12),
          _box(120),
          const SizedBox(height: 16),
          _box(24, 180),
          const SizedBox(height: 12),
          _box(56),
        ],
      ),
    );
  }
}

// ============================================================================
// ERROR STATE — friendly + retry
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
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded,
                color: ThixDS.danger, size: 40),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center, style: ThixDS.body),
            const SizedBox(height: 16),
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
                      horizontal: ThixDS.s20, vertical: ThixDS.s12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(ThixDS.rSm)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
