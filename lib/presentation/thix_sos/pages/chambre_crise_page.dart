/// THIX SOS — Chambre de crise (victime)
/// ✅ Charte CAF claire · angles droits · logique inchangée
/// Le live Agora reste une action manuelle et optionnelle (carte dédiée,
/// message persistant en cas d'échec).
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:thix_id/nav.dart';
import 'package:thix_id/models/chat/chat_conversation.dart';
import 'package:thix_id/l10n/app_localizations.dart';
import 'package:thix_id/presentation/chat/providers/chat_providers.dart' show chatServiceProvider;
import '../services/sos_crisis_media_service.dart';
import '../services/sos_remote_capture_service.dart';
import '../services/sos_victim_capture_daemon.dart';
import '../services/sos_evidence_service.dart';
import '../models/sos_models.dart';
import '../providers/sos_providers.dart';
import '../sos_ui.dart';
import 'sos_pin_page.dart';

const Duration _kMediaTimeout = Duration(seconds: 30);
const Duration _kQuickCooldown = Duration(seconds: 30);
const int _kMaxEvents = 30;

class ChambreCrisePage extends ConsumerStatefulWidget {
  const ChambreCrisePage({super.key, required this.incidentId, this.conversationId});
  final String incidentId;
  final String? conversationId;

  @override
  ConsumerState<ChambreCrisePage> createState() => _ChambreCrisePageState();
}

class _ChambreCrisePageState extends ConsumerState<ChambreCrisePage> with WidgetsBindingObserver {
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

    if (!SosU.isValidId(widget.incidentId)) {
      debugPrint('[ChambreCrise] ⚠️ incidentId invalide');
      return;
    }

    _uiTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final incident = ref.read(sosIncidentProvider(widget.incidentId)).valueOrNull;
      if (incident != null) {
        var d = DateTime.now().difference(incident.startedAt.toLocal());
        if (d.isNegative) d = Duration.zero;
        setState(() => _elapsed = d);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(sosHeartbeatControllerProvider.notifier).start(widget.incidentId);
      _loadConversationId();
      _pollConversation();
      // Le live Agora n'est PAS démarré automatiquement : action manuelle.
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('[ChambreCrise] 🔄 lifecycle: ${state.name}');
    if (state == AppLifecycleState.resumed && _camOn && mounted) _startCamera();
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
      await sosRetry(
        () => SosCrisisMediaService.instance.startVictimBroadcast(widget.incidentId),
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

  Future<void> _toggleCamera() async {
    if (_camBusy) return;
    HapticFeedback.mediumImpact();
    setState(() => _camBusy = true);
    try {
      if (_camOn) {
        await sosRetry(() => SosCrisisMediaService.instance.leave(), label: 'stopCamera', timeout: _kMediaTimeout);
        if (mounted) setState(() => _camOn = false);
      } else {
        await _startCamera();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _camFailed = true);
      _snack(SosU.friendlyError(e, AppLocalizations.of(context)));
    } finally {
      if (mounted) setState(() => _camBusy = false);
    }
  }

  void _dismissCamFailedBanner() {
    if (!mounted) return;
    setState(() => _camFailed = false);
  }

  Future<void> _loadConversationId() async {
    try {
      if (_resolvedConversationId == null) {
        final incident = await sosRetry(
          () => ref.read(sosServiceProvider).getIncidentById(widget.incidentId),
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
        _snack(SosU.friendlyError(e, AppLocalizations.of(context)));
      },
    );

    SosVictimCaptureDaemon.instance.start(
      incidentId: widget.incidentId,
      conversationId: _resolvedConversationId,
      onInfo: _snack,
    );
  }

  void _snack(String m) => sosSnack(context, m, color: SC.green);

  void _pollConversation() {
    _convPoll?.cancel();
    var tries = 0;
    _convPoll = Timer.periodic(const Duration(seconds: 2), (t) async {
      tries++;
      if (tries > 15 || !mounted) {
        t.cancel();
        return;
      }
      if (_resolvedConversationId != null && _resolvedConversationId!.isNotEmpty) {
        t.cancel();
        return;
      }
      try {
        final inc = await ref.read(sosServiceProvider).getIncidentById(widget.incidentId);
        final id = inc?.chatConversationId;
        if (id != null && id.isNotEmpty && mounted) {
          setState(() => _resolvedConversationId = id);
          _remoteCapture.listenAsVictim(incidentId: widget.incidentId, conversationId: id, onInfo: _snack);
          t.cancel();
        }
      } catch (_) {}
    });
  }

  String? _conv(SosIncident incident) => incident.chatConversationId ?? _resolvedConversationId;

  Future<void> _sendPhoto(SosIncident incident) async {
    if (_photoBusy || _videoBusy || _audioBusy) return;
    setState(() => _photoBusy = true);
    HapticFeedback.mediumImpact();
    final l10n = AppLocalizations.of(context);
    try {
      final e = await SosCrisisMediaService.instance.withCameraReleased(
        () => _evidence.takePhoto(incident.id, conversationId: _conv(incident), source: 'victim'),
      );
      if (!mounted) return;
      _snack(e == null ? l10n.t('sos_clip_unavailable') : (e.postedToChat ? l10n.t('sos_ev_photo_sent') : l10n.t('sos_ev_photo_captured')));
    } catch (e) {
      if (mounted) _snack(SosU.friendlyError(e, l10n));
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
        () => _evidence.recordVideo(incident.id, conversationId: _conv(incident), duration: const Duration(seconds: 60), source: 'victim'),
      );
      if (!mounted) return;
      _snack(e == null ? l10n.t('sos_clip_unavailable') : (e.postedToChat ? l10n.t('sos_ev_video_sent') : l10n.t('sos_ev_video_captured')));
    } catch (e) {
      if (mounted) _snack(SosU.friendlyError(e, l10n));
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
        final e = await _evidence.stopAudio(incident.id, conversationId: _conv(incident), source: 'victim');
        if (!mounted) return;
        setState(() => _audioBusy = false);
        _snack(e == null ? l10n.t('sos_clip_unavailable') : (e.postedToChat ? l10n.t('sos_ev_audio_sent') : l10n.t('sos_ev_audio_captured')));
      } catch (e) {
        if (mounted) {
          setState(() => _audioBusy = false);
          _snack(SosU.friendlyError(e, l10n));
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
      if (mounted) _snack(SosU.friendlyError(e, l10n));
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
      conversation = await sosRetry(() => ref.read(chatServiceProvider).getConversation(convId), label: 'getConversation');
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
    context.push(AppRoutes.chatDetail(convId), extra: conversation);
  }

  Future<void> _callContact(SosContact contact) async {
    final l10n = AppLocalizations.of(context);
    HapticFeedback.mediumImpact();
    final userId = await ref.read(sosServiceProvider).resolveContactUserId(contact);
    if (!mounted) return;
    if (userId == null) {
      _snack(l10n.t('sos_no_thix_account'));
      return;
    }
    _snack(l10n.t('sos_calling'));
  }

  Future<void> _sendQuickMessage(SosIncident incident, String text) async {
    final lastSent = _quickSentAt[text];
    if (lastSent != null && DateTime.now().difference(lastSent) < _kQuickCooldown) return;
    setState(() => _quickSentAt[text] = DateTime.now());
    HapticFeedback.lightImpact();

    final convId = incident.chatConversationId ?? _resolvedConversationId;

    try {
      await ref.read(sosServiceProvider).logEventPublic(incident.id, 'QUICK_MESSAGE', {'text': text});
    } catch (e) {
      debugPrint('[ChambreCrise] ❌ logEvent: $e');
    }

    if (convId != null && convId.isNotEmpty) {
      try {
        await sosRetry(
          () => ref.read(chatServiceProvider).sendMessage(conversationId: convId, content: text),
          label: 'quickMsg',
        );
      } catch (e) {
        debugPrint('[ChambreCrise] ❌ quickMsg chat: $e');
      }
    }

    if (!mounted) return;
    sosSnack(context, text, color: SC.green);
  }

  void _endSos() {
    HapticFeedback.mediumImpact();
    Navigator.push(context, MaterialPageRoute(builder: (_) => SosPinPage(incidentId: widget.incidentId, mode: SosPinMode.resolve)));
  }

  void _cancelSos() {
    HapticFeedback.mediumImpact();
    Navigator.push(context, MaterialPageRoute(builder: (_) => SosPinPage(incidentId: widget.incidentId, mode: SosPinMode.cancel)));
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final incidentAsync = ref.watch(sosIncidentProvider(widget.incidentId));
    final eventsAsync = ref.watch(sosEventsProvider(widget.incidentId));
    final contactsAsync = ref.watch(sosContactsProvider);

    return SosScaffold(
      body: incidentAsync.when(
        loading: () => const SosSkeleton(),
        error: (e, _) => SafeArea(child: SosErrorState(message: SosU.friendlyError(e, l10n), onRetry: () => ref.invalidate(sosIncidentProvider(widget.incidentId)))),
        data: (incident) {
          if (incident == null) {
            return SafeArea(child: SosErrorState(message: l10n.t('sos_incident_not_found'), onRetry: () => ref.invalidate(sosIncidentProvider(widget.incidentId))));
          }

          final circleContacts = contactsAsync.maybeWhen(
            data: (all) => all.where((c) => c.circle == incident.activeCircle).toList(),
            orElse: () => <SosContact>[],
          );

          return Column(children: [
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
                color: SC.red,
                backgroundColor: Colors.white,
                onRefresh: () async {
                  ref.invalidate(sosIncidentProvider(widget.incidentId));
                  ref.invalidate(sosEventsProvider(widget.incidentId));
                  ref.invalidate(sosContactsProvider);
                },
                child: ListView(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 32 + MediaQuery.of(context).padding.bottom),
                  children: [
                    _StatusStrip(incident: incident, camOn: _camOn),
                    const SizedBox(height: 16),
                    _LiveVideoOptInCard(
                      camOn: _camOn,
                      camBusy: _camBusy,
                      camFailed: _camFailed,
                      onActivate: _toggleCamera,
                      onDismissFailure: _dismissCamFailedBanner,
                    ),
                    const SizedBox(height: 16),
                    SosSection(l10n.t('sos_section_location')),
                    const SizedBox(height: 8),
                    _LiveMapCard(incident: incident),
                    const SizedBox(height: 22),
                    SosSection('${l10n.t('sos_section_rescuers')} — ${l10n.t('sos_circle')} ${incident.activeCircle}'),
                    const SizedBox(height: 8),
                    if (circleContacts.isEmpty)
                      SosEmpty(l10n.t('sos_no_rescuers_circle'), icon: Icons.person_add_alt_1_rounded)
                    else
                      ...circleContacts.map((c) => _ResponderTile(contact: c, onCall: () => _callContact(c))),
                    const SizedBox(height: 22),
                    SosSection(l10n.t('sos_section_communication')),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(child: _ComButton(icon: Icons.photo_camera_rounded, label: _photoBusy ? '…' : l10n.t('sos_photo'), color: SC.green, onTap: _photoBusy ? () {} : () => _sendPhoto(incident))),
                      const SizedBox(width: 8),
                      Expanded(child: _ComButton(icon: Icons.videocam_rounded, label: _videoBusy ? l10n.t('sos_clip_busy') : l10n.t('sos_video_60'), color: SC.amber, onTap: _videoBusy ? () {} : () => _sendVideo60(incident))),
                      const SizedBox(width: 8),
                      Expanded(child: _ComButton(icon: _audioBusy ? Icons.stop_rounded : Icons.mic_rounded, label: _audioBusy ? l10n.t('sos_audio_stop') : l10n.t('sos_audio_20'), color: SC.red, active: _audioBusy, onTap: () => _toggleAudio20(incident))),
                      const SizedBox(width: 8),
                      Expanded(child: _ComButton(icon: Icons.chat_bubble_outline_rounded, label: l10n.t('sos_chat'), color: SC.green, onTap: () => _openChat(incident))),
                    ]),
                    if (_clipBusy) ...[
                      const SizedBox(height: 8),
                      Text(l10n.t('sos_clip_recording'), style: sosT(11.5, w: FontWeight.w600, c: SC.muted)),
                    ],
                    const SizedBox(height: 22),
                    SosSection(l10n.t('sos_section_quick')),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final msg in _quickMessages(l10n))
                        _QuickMsg(
                          label: msg,
                          sent: _quickSentAt[msg] != null && DateTime.now().difference(_quickSentAt[msg]!) < _kQuickCooldown,
                          onTap: () => _sendQuickMessage(incident, msg),
                        ),
                    ]),
                    const SizedBox(height: 22),
                    SosSection(l10n.t('sos_section_system')),
                    const SizedBox(height: 8),
                    _SystemRow(incident: incident),
                    const SizedBox(height: 22),
                    SosSection(l10n.t('sos_section_events')),
                    const SizedBox(height: 8),
                    eventsAsync.when(
                      loading: () => const SosSkeleton(compact: true),
                      error: (_, __) => SosEmpty(l10n.t('sos_events_error'), icon: Icons.error_outline_rounded),
                      data: (events) {
                        if (events.isEmpty) return SosEmpty(l10n.t('sos_no_events'), icon: Icons.history_rounded);
                        return SosCard(
                          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                          child: Column(children: events.take(_kMaxEvents).map((e) => _EventTile(event: e)).toList()),
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    SosCard(
                      accent: SC.red,
                      onTap: _cancelSos,
                      child: Row(children: [
                        const Icon(Icons.lock_outline_rounded, color: SC.red),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(l10n.t('sos_cancel_sos'), style: sosT(14, w: FontWeight.w800, c: SC.red)),
                            Text(l10n.t('sos_pin_required'), style: sosT(12, w: FontWeight.w500, c: SC.muted)),
                          ]),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: SC.faint),
                      ]),
                    ),
                  ],
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📹 Carte d'activation du live (optionnelle)
// ═══════════════════════════════════════════════════════════════════════════
class _LiveVideoOptInCard extends StatelessWidget {
  const _LiveVideoOptInCard({
    required this.camOn,
    required this.camBusy,
    required this.camFailed,
    required this.onActivate,
    required this.onDismissFailure,
  });
  final bool camOn, camBusy, camFailed;
  final VoidCallback onActivate, onDismissFailure;

  @override
  Widget build(BuildContext context) {
    if (camOn) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);

    if (camFailed) {
      return SosCard(
        accent: SC.amber,
        fill: SC.amberSoft,
        border: SC.amber.withValues(alpha: 0.4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.videocam_off_outlined, color: SC.amber, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(l10n.t('sos_live_video_unavailable_title'), style: sosT(13.5, w: FontWeight.w800, c: SC.amberDark))),
            Semantics(
              button: true,
              label: l10n.t('common_close'),
              child: InkWell(onTap: onDismissFailure, child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.close_rounded, size: 18, color: SC.muted))),
            ),
          ]),
          const SizedBox(height: 8),
          Text(l10n.t('sos_live_video_unavailable_hint'), style: sosT(12, w: FontWeight.w500, c: SC.muted, h: 1.4)),
          const SizedBox(height: 12),
          SosBtn(label: l10n.t('sos_live_video_retry'), icon: Icons.refresh_rounded, kind: SosBtnKind.amber, expand: false, height: 42, busy: camBusy, onPressed: onActivate),
        ]),
      );
    }

    return SosCard(
      child: Row(children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(color: SC.greenSoft, borderRadius: BorderRadius.circular(kSRs)),
          child: Icon(camBusy ? Icons.sync_rounded : Icons.videocam_outlined, color: SC.green, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l10n.t('sos_live_video_optional_title'), style: sosT(13.5, w: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(camBusy ? l10n.t('sos_live_video_connecting') : l10n.t('sos_live_video_optional_hint'), style: sosT(11.5, w: FontWeight.w500, c: SC.muted)),
          ]),
        ),
        const SizedBox(width: 8),
        SosBtn(label: l10n.t('sos_live_video_activate'), expand: false, height: 40, busy: camBusy, onPressed: onActivate),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// En-tête + bandeau d'état
// ═══════════════════════════════════════════════════════════════════════════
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
  final String publicId, elapsed;
  final SosStatus status;
  final VoidCallback onBack, onEnd;
  final bool camOn;
  final VoidCallback? onToggleCam;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SosTopBar(
        title: l10n.t('sos_crisis_room'),
        subtitle: publicId,
        onLeading: onBack,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: SosBtn(label: l10n.t('sos_end'), kind: SosBtnKind.outlineDanger, expand: false, height: 36, onPressed: onEnd),
          ),
        ],
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: SC.line))),
        child: Row(children: [
          const Icon(Icons.timer_outlined, size: 18, color: SC.red),
          const SizedBox(width: 6),
          Text(elapsed, style: sosT(18, w: FontWeight.w900, c: SC.red)),
          const Spacer(),
          SosChip(
            label: camOn ? 'LIVE' : 'CAM',
            icon: camOn ? Icons.videocam_rounded : Icons.videocam_off_rounded,
            color: camOn ? SC.red : SC.muted,
            filled: camOn,
            onTap: onToggleCam,
          ),
          const SizedBox(width: 8),
          SosPill(status.labelFr.toUpperCase(), color: SC.green),
        ]),
      ),
    ]);
  }
}

class _StatusStrip extends StatelessWidget {
  const _StatusStrip({required this.incident, this.camOn = false});
  final SosIncident incident;
  final bool camOn;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(children: [
      Expanded(
        child: SosStatTile(
          icon: Icons.location_on_rounded,
          label: l10n.t('sos_status_location'),
          value: incident.hasLocation ? l10n.t('sos_status_active') : l10n.t('sos_status_waiting'),
          active: incident.hasLocation,
        ),
      ),
      const SizedBox(width: 8),
      Expanded(child: SosStatTile(icon: Icons.favorite_rounded, label: 'Heartbeat', value: l10n.t('sos_status_active'), active: true)),
      const SizedBox(width: 8),
      Expanded(child: SosStatTile(icon: Icons.videocam_rounded, label: l10n.t('sos_status_camera'), value: camOn ? 'LIVE' : 'OFF', active: camOn)),
    ]);
  }
}

class _LiveMapCard extends StatelessWidget {
  const _LiveMapCard({required this.incident});
  final SosIncident incident;

  String _fmt(DateTime d) {
    final l = d.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(l.hour)}:${two(l.minute)}:${two(l.second)}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasPos = incident.hasLocation && incident.lastLat != null && incident.lastLng != null;
    return Container(
      height: 190,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: SC.greenSoft, borderRadius: BorderRadius.circular(kSR), border: Border.all(color: SC.line)),
      child: Stack(children: [
        const Positioned.fill(child: CustomPaint(painter: SosGridPainter())),
        Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(kSRs), border: Border.all(color: SC.line)),
              child: Icon(hasPos ? Icons.my_location_rounded : Icons.location_off_rounded, color: hasPos ? SC.green : SC.faint, size: 25),
            ),
            const SizedBox(height: 8),
            Text(l10n.t('sos_map_disabled'), textAlign: TextAlign.center, style: sosT(11.5, w: FontWeight.w600, c: SC.muted)),
          ]),
        ),
        if (hasPos)
          Positioned(
            left: 10,
            top: 10,
            right: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(kSRs), border: Border.all(color: SC.line)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l10n.t('sos_current_position'), style: sosT(10.5, w: FontWeight.w700, c: SC.muted)),
                Text('${incident.lastLat!.toStringAsFixed(5)}, ${incident.lastLng!.toStringAsFixed(5)}', style: sosT(13, w: FontWeight.w800)),
                if (incident.lastLocationAt != null) Text('MAJ ${_fmt(incident.lastLocationAt!)}', style: sosT(10, w: FontWeight.w600, c: SC.faint)),
              ]),
            ),
          ),
      ]),
    );
  }
}

class _ResponderTile extends StatelessWidget {
  const _ResponderTile({required this.contact, required this.onCall});
  final SosContact contact;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SosCard(
        padding: const EdgeInsets.all(10),
        child: Row(children: [
          SosAvatar(url: contact.photoUrl, name: contact.name, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(SosU.sanitize(contact.name, maxLength: 60), maxLines: 1, overflow: TextOverflow.ellipsis, style: sosT(13.5, w: FontWeight.w800)),
              Text(
                contact.thixId ?? (contact.available ? l10n.t('sos_available') : l10n.t('sos_unavailable')),
                style: sosT(11.5, w: FontWeight.w700, c: SC.green),
              ),
            ]),
          ),
          Semantics(
            button: true,
            label: '${l10n.t('sos_call')} ${contact.name}',
            child: Material(
              color: SC.greenSoft,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kSRs), side: BorderSide(color: SC.green.withValues(alpha: 0.35))),
              child: InkWell(onTap: onCall, child: const SizedBox(width: 40, height: 40, child: Icon(Icons.phone_rounded, color: SC.green, size: 20))),
            ),
          ),
        ]),
      ),
    );
  }
}

class _ComButton extends StatelessWidget {
  const _ComButton({required this.icon, required this.label, required this.color, required this.onTap, this.active = false});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: active ? color : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kSR), side: BorderSide(color: active ? color : SC.line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
            child: Column(children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: active ? Colors.white.withValues(alpha: 0.2) : color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(kSRs)),
                child: Icon(icon, color: active ? Colors.white : color, size: 20),
              ),
              const SizedBox(height: 8),
              Text(label, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: sosT(10.5, w: FontWeight.w800, c: active ? Colors.white : SC.text, h: 1.2)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _QuickMsg extends StatelessWidget {
  const _QuickMsg({required this.label, required this.onTap, this.sent = false});
  final String label;
  final VoidCallback onTap;
  final bool sent;

  @override
  Widget build(BuildContext context) {
    return SosChip(
      label: label,
      icon: sent ? Icons.check_rounded : null,
      color: sent ? SC.green : SC.muted,
      onTap: sent ? null : onTap,
    );
  }
}

class _SystemRow extends StatelessWidget {
  const _SystemRow({required this.incident});
  final SosIncident incident;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final low = (incident.batteryPct ?? 100) < 20;
    return SosCard(
      child: Row(children: [
        const Icon(Icons.favorite_rounded, color: SC.red, size: 18),
        const SizedBox(width: 8),
        Text('HEARTBEAT', style: sosT(12, w: FontWeight.w800, ls: 0.6)),
        const Spacer(),
        if (incident.batteryPct != null) ...[
          Icon(Icons.battery_std_rounded, size: 17, color: low ? SC.red : SC.green),
          const SizedBox(width: 4),
          Text('${incident.batteryPct}%', style: sosT(13, w: FontWeight.w800, c: low ? SC.red : SC.green)),
        ] else
          Text('${l10n.t('sos_circle')} ${incident.activeCircle}', style: sosT(12, w: FontWeight.w600, c: SC.muted)),
      ]),
    );
  }
}

class _EventTile extends StatelessWidget {
  const _EventTile({required this.event});
  final SosEvent event;

  String _label(AppLocalizations l10n) {
    final p = event.payload;
    final text = SosU.sanitize(p?['text']?.toString());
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
        return p?['posted_to_chat'] == true ? '📸 ${l10n.t('sos_ev_photo_sent')}' : '📸 ${l10n.t('sos_ev_photo_captured')}';
      case 'EVIDENCE_VIDEO':
        return p?['posted_to_chat'] == true ? '🎥 ${l10n.t('sos_ev_video_sent')}' : '🎥 ${l10n.t('sos_ev_video_captured')}';
      case 'EVIDENCE_AUDIO':
        return p?['posted_to_chat'] == true ? '🎤 ${l10n.t('sos_ev_audio_sent')}' : '🎤 ${l10n.t('sos_ev_audio_captured')}';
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
        return SosU.sanitize(event.type, maxLength: 60);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = event.createdAt.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    final time = '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 58, child: Text(time, style: sosT(11, w: FontWeight.w700, c: SC.muted))),
        Container(width: 7, height: 7, margin: const EdgeInsets.only(top: 4, right: 10), color: SC.red),
        Expanded(child: Text(_label(l10n), style: sosT(12.5, w: FontWeight.w600, h: 1.3))),
      ]),
    );
  }
}
