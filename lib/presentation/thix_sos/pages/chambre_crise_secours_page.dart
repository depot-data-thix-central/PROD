/// THIX SOS — Chambre de crise (secours)
/// ✅ Charte CAF claire · angles droits · logique inchangée
import 'dart:async';
import 'package:go_router/go_router.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:thix_id/l10n/app_localizations.dart';
import 'package:thix_id/models/chat/call_status.dart';
import 'package:thix_id/models/chat/chat_conversation.dart';
import 'package:thix_id/nav.dart';
import 'package:thix_id/presentation/chat/widgets/image_viewer.dart';
import 'package:thix_id/services/chat/call_signaling_service.dart';
import '../models/sos_models.dart';
import '../providers/sos_providers.dart';
import '../services/sos_crisis_media_service.dart';
import '../services/sos_remote_capture_service.dart';
import '../sos_ui.dart';

const Duration _kMediaTimeout = Duration(seconds: 30);
const Duration _kHistoryTimeout = Duration(seconds: 20);
const int _kMaxHistory = 200;

class _JournalRow {
  final String type;
  final DateTime at;
  final Map<String, dynamic> payload;
  _JournalRow({required this.type, required this.at, this.payload = const {}});
}

class _EvidenceItem {
  final String type;
  final String? url;
  final bool posted;
  final String? error;
  final DateTime at;
  _EvidenceItem({required this.type, this.url, this.posted = false, this.error, required this.at});
}

class ChambreCriseSecoursPage extends ConsumerStatefulWidget {
  const ChambreCriseSecoursPage({super.key, required this.incidentId, this.victimUserId});
  final String incidentId;
  final String? victimUserId;

  @override
  ConsumerState<ChambreCriseSecoursPage> createState() => _ChambreCriseSecoursPageState();
}

class _ChambreCriseSecoursPageState extends ConsumerState<ChambreCriseSecoursPage> with WidgetsBindingObserver {
  final _media = SosCrisisMediaService.instance;
  final _remote = SosRemoteCaptureService.instance;

  StreamSubscription<Set<int>>? _uidsSub;
  RealtimeChannel? _eventsCh;
  Timer? _clock;

  SosIncident? _incident;

  Set<int> _remotes = {};
  final List<_EvidenceItem> _evidence = [];
  final List<_JournalRow> _journal = [];

  bool _joining = true;
  String? _error;
  bool _muted = false;
  bool _busy = false;
  bool _audioArmed = false;
  bool _surveillance = false;
  String? _conversationId;
  Duration _elapsed = Duration.zero;

  String? _latestPhotoUrlCache;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    if (!SosU.isValidId(widget.incidentId)) {
      debugPrint('[SecoursRoom] ⚠️ incidentId invalide');
      setState(() {
        _joining = false;
        _error = 'ID incident invalide';
      });
      return;
    }

    _uidsSub = _media.remoteUidsStream.listen((s) {
      if (mounted) setState(() => _remotes = s);
    });

    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final inc = _incident ?? ref.read(sosIncidentProvider(widget.incidentId)).valueOrNull;
      if (inc != null) {
        var d = DateTime.now().difference(inc.startedAt.toLocal());
        if (d.isNegative) d = Duration.zero;
        setState(() => _elapsed = d);
      }
    });
    _bootstrap();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('[SecoursRoom] 🔄 lifecycle: ${state.name}');
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      try {
        _media.leave();
      } catch (e) {
        debugPrint('[SecoursRoom] ⚠️ leave on pause: $e');
      }
    } else if (state == AppLifecycleState.resumed && mounted) {
      _connect();
    }
  }

  Future<void> _bootstrap() async {
    await _loadHistory();
    _subscribeEvents();
    await _connect();
  }

  Future<void> _loadHistory() async {
    try {
      final rows = await sosRetry(
        () => Supabase.instance.client.from('thix_sos_events').select().eq('incident_id', widget.incidentId).order('created_at', ascending: false).limit(_kMaxHistory),
        label: 'loadEventsHistory',
        timeout: _kHistoryTimeout,
      );
      for (final rec in (rows as List).reversed) {
        _ingest(Map<String, dynamic>.from(rec as Map), fromHistory: true);
      }
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('[SecoursRoom] ❌ history events: $e');
    }

    try {
      final evs = await sosRetry(
        () => Supabase.instance.client.from('thix_sos_evidence').select().eq('incident_id', widget.incidentId).order('created_at', ascending: false),
        label: 'loadEvidenceHistory',
        timeout: _kHistoryTimeout,
      );
      for (final rec in evs as List) {
        final m = Map<String, dynamic>.from(rec as Map);
        final type = 'EVIDENCE_${(m['type'] ?? '').toString().toUpperCase()}';
        final url = m['url']?.toString();
        if (_evidence.any((e) => e.url != null && e.url == url)) continue;
        _evidence.add(_EvidenceItem(
          type: type,
          url: url,
          posted: m['posted_to_chat'] == true,
          at: DateTime.tryParse('${m['created_at']}') ?? DateTime.now(),
        ));
      }
      _latestPhotoUrlCache = _computeLatestPhoto();
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('[SecoursRoom] ❌ history evidence: $e');
    }
  }

  void _ingest(Map<String, dynamic> rec, {bool fromHistory = false}) {
    final type = (rec['type'] ?? rec['event_type'] ?? '').toString();
    if (type.isEmpty) return;
    final meta = Map<String, dynamic>.from((rec['payload'] as Map?) ?? {});
    final at = DateTime.tryParse('${rec['created_at']}') ?? DateTime.now();
    _journal.insert(0, _JournalRow(type: type, at: at, payload: meta));
    if (type.startsWith('EVIDENCE_')) {
      _evidence.insert(
        0,
        _EvidenceItem(type: type, url: meta['url']?.toString(), posted: meta['posted_to_chat'] == true, error: meta['error']?.toString(), at: at),
      );
      _latestPhotoUrlCache = _computeLatestPhoto();
    }
    if (!fromHistory && mounted) {
      final l10n = AppLocalizations.of(context);
      if (type == 'EVIDENCE_PHOTO') _toast(l10n.t('sos_ev_photo_received'));
      if (type == 'EVIDENCE_VIDEO') _toast(l10n.t('sos_ev_video_received'));
      if (type == 'EVIDENCE_AUDIO') _toast(l10n.t('sos_ev_audio_received'));
      if (type == 'EVIDENCE_FAILED') _toast(l10n.t('sos_ev_failed'));
    }
  }

  String? _computeLatestPhoto() {
    for (final e in _evidence) {
      if (e.type == 'EVIDENCE_PHOTO' && SosU.isValidUrl(e.url)) return e.url;
    }
    return null;
  }

  void _subscribeEvents() {
    try {
      _eventsCh = Supabase.instance.client
          .channel('sos-room-${widget.incidentId}')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'thix_sos_events',
            filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'incident_id', value: widget.incidentId),
            callback: (payload) {
              if (!mounted) return;
              setState(() => _ingest(Map<String, dynamic>.from(payload.newRecord)));
            },
          )
          .subscribe();
    } catch (e) {
      debugPrint('[SecoursRoom] ❌ subscribeEvents: $e');
    }
  }

  Future<void> _connect() async {
    setState(() {
      _joining = true;
      _error = null;
    });
    try {
      if (!kIsWeb) {
        try {
          await sosRetry(() => _media.joinAsResponder(widget.incidentId), label: 'joinAgora', timeout: _kMediaTimeout);
        } catch (e) {
          debugPrint('[SecoursRoom] ⚠️ Live Agora optionnel: $e');
        }
      }
      final incident = await sosRetry(() => ref.read(sosServiceProvider).getIncidentForRescue(widget.incidentId), label: 'getIncidentForRescue');
      _incident = incident;
      _conversationId = incident?.chatConversationId;
      await ref.read(sosServiceProvider).logEventPublic(
        widget.incidentId,
        'RESCUE_JOINED_CRISIS_ROOM',
        {'role': 'secours', 'conversation_id': _conversationId},
      );
      debugPrint('[SecoursRoom] ✓ Connected');

      if (_conversationId == null || _conversationId!.isEmpty) {
        for (var i = 0; i < 8 && mounted; i++) {
          await Future.delayed(const Duration(seconds: 2));
          final again = await ref.read(sosServiceProvider).getIncidentForRescue(widget.incidentId);
          if (again?.chatConversationId != null) {
            if (!mounted) return;
            setState(() {
              _incident = again;
              _conversationId = again!.chatConversationId;
            });
            break;
          }
        }
      }
    } catch (e) {
      debugPrint('[SecoursRoom] ❌ connect: $e');
      if (mounted) setState(() => _error = SosU.friendlyError(e, AppLocalizations.of(context)));
    }
    if (mounted) setState(() => _joining = false);
  }

  Future<void> _photo() async {
    if (_busy || !mounted) return;
    HapticFeedback.mediumImpact();
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await sosRetry(() => _remote.requestPhoto(widget.incidentId), label: 'requestPhoto');
      if (mounted) _toast(l10n.t('sos_cmd_photo'));
    } catch (e) {
      if (mounted) _toast(SosU.friendlyError(e, l10n));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _video(int seconds) async {
    if (_busy || !mounted) return;
    HapticFeedback.mediumImpact();
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await sosRetry(() => _remote.requestVideo(widget.incidentId, seconds: seconds), label: 'requestVideo');
      if (mounted) _toast(l10n.t('sos_cmd_video'));
    } catch (e) {
      if (mounted) _toast(SosU.friendlyError(e, l10n));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _toggleAudio() async {
    if (_busy || !mounted) return;
    HapticFeedback.mediumImpact();
    final l10n = AppLocalizations.of(context);

    if (!_audioArmed) {
      final hasPerm = await _ensureMicPermission();
      if (!hasPerm) {
        _toast(l10n.t('sos_error_permission'));
        return;
      }
    }

    setState(() => _busy = true);
    try {
      if (_audioArmed) {
        await sosRetry(() => _remote.requestAudioStop(widget.incidentId), label: 'audioStop');
        _audioArmed = false;
        if (mounted) _toast(l10n.t('sos_cmd_audio_stop'));
      } else {
        await sosRetry(() => _remote.requestAudioStart(widget.incidentId), label: 'audioStart');
        _audioArmed = true;
        if (mounted) _toast(l10n.t('sos_cmd_audio_start'));
      }
    } catch (e) {
      if (mounted) _toast(SosU.friendlyError(e, l10n));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<bool> _ensureMicPermission() async {
    if (kIsWeb) return true;
    try {
      final status = await Permission.microphone.status;
      if (status.isGranted) return true;
      final res = await Permission.microphone.request();
      return res.isGranted;
    } catch (e) {
      debugPrint('[SecoursRoom] ⚠️ permission micro: $e');
      return false;
    }
  }

  Future<void> _toggleSurveillance() async {
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    final l10n = AppLocalizations.of(context);
    try {
      if (_surveillance) {
        await sosRetry(() => _remote.requestSurveillanceOff(widget.incidentId), label: 'surveillanceOff');
        _surveillance = false;
        if (mounted) _toast(l10n.t('sos_cmd_surveillance_off'));
      } else {
        await sosRetry(() => _remote.requestSurveillanceOn(widget.incidentId), label: 'surveillanceOn');
        _surveillance = true;
        if (mounted) _toast(l10n.t('sos_cmd_surveillance_on'));
      }
    } catch (e) {
      if (mounted) _toast(SosU.friendlyError(e, l10n));
    }
    if (mounted) setState(() {});
  }

  Future<void> _callVictim() async {
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    final l10n = AppLocalizations.of(context);
    final victimId = widget.victimUserId;
    if (victimId == null || victimId.isEmpty) {
      _toast(l10n.t('sos_victim_unknown'));
      return;
    }
    try {
      await sosRetry(() => CallSignalingService().startCall(calleeId: victimId, type: CallType.audio), label: 'callVictim');
      if (mounted) _toast(l10n.t('sos_calling'));
    } catch (e) {
      if (mounted) _toast(SosU.friendlyError(e, l10n));
    }
  }

  void _openChat(SosIncident? incident) {
    final id = _conversationId ?? incident?.chatConversationId;
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    if (id == null || id.isEmpty) {
      _toast(l10n.t('sos_chat_not_ready'));
      return;
    }
    final conversation = ChatConversation(
      id: id,
      isGroup: true,
      groupName: 'THIX CHAT ${incident?.publicId ?? ''}',
      participantIds: const [],
      updatedAt: DateTime.now(),
    );
    HapticFeedback.selectionClick();
    context.push(AppRoutes.chatDetail(id), extra: conversation);
  }

  void _openInstructions() {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final ctrl = TextEditingController();
    final presets = [
      l10n.t('sos_instruct_calm'),
      l10n.t('sos_instruct_talk'),
      l10n.t('sos_instruct_room'),
      l10n.t('sos_instruct_clip'),
      l10n.t('sos_instruct_stay'),
    ];

    Future<void> send(BuildContext ctx, String text, String label) async {
      Navigator.pop(ctx);
      HapticFeedback.lightImpact();
      try {
        await sosRetry(() => _remote.requestInstruct(widget.incidentId, text), label: label);
        if (mounted) _toast(l10n.t('sos_instruct_sent'));
      } catch (e) {
        if (mounted) _toast(SosU.friendlyError(e, l10n));
      }
    }

    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(kSR))),
      clipBehavior: Clip.antiAlias,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SosStripe(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SosSection(l10n.t('sos_instruct_title')),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final t in presets) SosChip(label: t, icon: Icons.campaign_rounded, color: SC.green, onTap: () => send(ctx, t, 'instruct')),
              ]),
              const SizedBox(height: 14),
              Semantics(
                textField: true,
                label: l10n.t('sos_instruct_custom'),
                child: TextField(controller: ctrl, maxLength: 280, style: sosT(14, w: FontWeight.w600), decoration: sosInput(l10n.t('sos_instruct_custom'))),
              ),
              const SizedBox(height: 12),
              SosBtn(
                label: l10n.t('sos_send_group'),
                icon: Icons.send_rounded,
                kind: SosBtnKind.danger,
                onPressed: () {
                  final t = SosU.sanitize(ctrl.text, maxLength: 280);
                  if (t.isEmpty) return;
                  send(ctx, t, 'instructCustom');
                },
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  void _toast(String m) => sosSnack(context, m, color: SC.green, duration: const Duration(seconds: 2));

  String _fmtDuration(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  String _fmtClock(DateTime at) {
    final l = at.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(l.hour)}:${two(l.minute)}:${two(l.second)}';
  }

  String _journalLabel(_JournalRow r, AppLocalizations l10n) {
    final text = SosU.sanitize(r.payload['text']?.toString());
    switch (r.type) {
      case 'CMD_INSTRUCT':
        return '${l10n.t('sos_ev_instruct')}: ${text.isNotEmpty ? text : '—'}';
      case 'CMD_CAPTURE_PHOTO':
        return l10n.t('sos_cmd_photo');
      case 'CMD_CAPTURE_VIDEO':
        return '${l10n.t('sos_cmd_video')} ${r.payload['seconds'] ?? 10}s';
      case 'CMD_CAPTURE_CLIP_10':
        return l10n.t('sos_cmd_clip');
      case 'CMD_CAPTURE_AUDIO_START':
        return l10n.t('sos_cmd_audio_start');
      case 'CMD_CAPTURE_AUDIO_STOP':
        return l10n.t('sos_cmd_audio_stop');
      case 'CMD_SURVEILLANCE_ON':
        return l10n.t('sos_cmd_surveillance_on');
      case 'CMD_SURVEILLANCE_OFF':
        return l10n.t('sos_cmd_surveillance_off');
      case 'EVIDENCE_PHOTO':
        return r.payload['posted_to_chat'] == true ? l10n.t('sos_ev_photo_sent') : l10n.t('sos_ev_photo_captured');
      case 'EVIDENCE_VIDEO':
        return l10n.t('sos_ev_video_captured');
      case 'EVIDENCE_AUDIO':
        return l10n.t('sos_ev_audio_captured');
      case 'EVIDENCE_FAILED':
        return l10n.t('sos_ev_failed');
      case 'RESCUE_JOINED_CRISIS_ROOM':
        return l10n.t('sos_ev_rescue_joined');
      case 'SOS_STARTED':
        return l10n.t('sos_ev_started');
      case 'SOS_CREATED':
        return l10n.t('sos_ev_created');
      case 'QUICK_MESSAGE':
        return '${l10n.t('sos_victim_label')}: $text';
      default:
        return SosU.sanitize(r.type, maxLength: 60);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock?.cancel();
    _uidsSub?.cancel();
    try {
      final ch = _eventsCh;
      if (ch != null) {
        ch.unsubscribe();
        Supabase.instance.client.removeChannel(ch);
      }
    } catch (e) {
      debugPrint('[SecoursRoom] ⚠️ removeChannel: $e');
    }
    try {
      _media.leave();
    } catch (e) {
      debugPrint('[SecoursRoom] ⚠️ leave on dispose: $e');
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final incident = _incident ?? ref.watch(sosIncidentProvider(widget.incidentId)).valueOrNull;

    final engine = _media.engine;
    final channel = _media.channel;
    final remoteUid = _remotes.isEmpty ? null : _remotes.first;
    final hasLive = !kIsWeb && !_joining && engine != null && channel != null && remoteUid != null;

    if (_error != null && incident == null) {
      return SosScaffold(body: SafeArea(child: SosErrorState(message: _error!, onRetry: _bootstrap)));
    }

    return DefaultTabController(
      length: 2,
      child: SosScaffold(
        body: Column(children: [
          SosTopBar(
            title: incident?.publicId ?? l10n.t('sos_command_center'),
            subtitle: '⏱ ${_fmtDuration(_elapsed)}  •  ${l10n.t('sos_circle')} ${incident?.activeCircle ?? 1}',
            actions: [
              IconButton(tooltip: l10n.t('sos_group'), onPressed: () => _openChat(incident), icon: const Icon(Icons.forum_rounded, color: SC.green)),
              IconButton(
                tooltip: _muted ? l10n.t('sos_mic_on') : l10n.t('sos_mic_mute'),
                onPressed: () async {
                  HapticFeedback.selectionClick();
                  await _media.setMuted(!_muted);
                  if (mounted) setState(() => _muted = !_muted);
                },
                icon: Icon(_muted ? Icons.mic_off_rounded : Icons.mic_rounded, color: _muted ? SC.red : SC.green),
              ),
            ],
          ),
          // ── Zone vidéo / dernière preuve ──
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.30,
            child: Container(
              margin: const EdgeInsets.all(12),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(color: SC.greenSoft, borderRadius: BorderRadius.circular(kSR), border: Border.all(color: SC.line)),
              child: Stack(fit: StackFit.expand, children: [
                const Positioned.fill(child: CustomPaint(painter: SosGridPainter())),
                if (hasLive)
                  AgoraVideoView(
                    controller: VideoViewController.remote(
                      rtcEngine: engine!,
                      canvas: VideoCanvas(uid: remoteUid!),
                      connection: RtcConnection(channelId: channel!),
                    ),
                  )
                else if (_latestPhotoUrlCache != null)
                  CachedNetworkImageSafe(url: _latestPhotoUrlCache!)
                else
                  Center(
                    child: _joining
                        ? const CircularProgressIndicator(color: SC.green)
                        : Column(mainAxisSize: MainAxisSize.min, children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(kSRs), border: Border.all(color: SC.line)),
                              child: const Icon(Icons.satellite_alt_rounded, color: SC.faint, size: 28),
                            ),
                            const SizedBox(height: 10),
                            Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: Text(l10n.t('sos_no_live'), textAlign: TextAlign.center, style: sosT(12, w: FontWeight.w600, c: SC.muted))),
                          ]),
                  ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: SosPill(
                    hasLive ? '● LIVE' : (_latestPhotoUrlCache != null ? '● ${l10n.t('sos_latest_evidence')}' : '○ ${l10n.t('sos_offline')}'),
                    color: hasLive ? SC.red : (_latestPhotoUrlCache != null ? SC.amber : SC.muted),
                    filled: hasLive || _latestPhotoUrlCache != null,
                  ),
                ),
                if (_surveillance) const Positioned(top: 8, right: 8, child: SosPill('🛰 10s', color: SC.green, filled: true)),
              ]),
            ),
          ),
          // ── Infos incident ──
          if (incident != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                SosChip(
                  icon: Icons.location_on_rounded,
                  label: incident.hasLocation && incident.lastLat != null && incident.lastLng != null
                      ? '${incident.lastLat!.toStringAsFixed(4)}, ${incident.lastLng!.toStringAsFixed(4)}'
                      : l10n.t('sos_position_unknown'),
                  color: SC.green,
                  onTap: () async {
                    if (incident.hasLocation && incident.lastLat != null && incident.lastLng != null) {
                      final url = 'https://www.google.com/maps?q=${incident.lastLat},${incident.lastLng}';
                      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
                    }
                  },
                ),
                const SosChip(icon: Icons.favorite_rounded, label: 'Heartbeat', color: SC.green),
                SosChip(
                  icon: Icons.battery_std_rounded,
                  label: incident.batteryPct != null ? '${incident.batteryPct}%' : l10n.t('sos_battery_unknown'),
                  color: (incident.batteryPct ?? 100) < 20 ? SC.red : SC.green,
                ),
                SosChip(
                  icon: Icons.forum_rounded,
                  label: _conversationId != null ? l10n.t('sos_group_ok') : l10n.t('sos_group_waiting'),
                  color: _conversationId != null ? SC.green : SC.amber,
                  onTap: () => _openChat(incident),
                ),
              ]),
            ),
          // ── Commandes ──
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              _ControlChip(icon: Icons.photo_camera_rounded, label: l10n.t('sos_photo'), onTap: _busy ? null : _photo),
              _ControlChip(icon: Icons.videocam_rounded, label: l10n.t('sos_clip'), onTap: _busy ? null : () => _video(10)),
              _ControlChip(icon: Icons.videocam_outlined, label: l10n.t('sos_video_60'), onTap: _busy ? null : () => _video(60)),
              _ControlChip(
                icon: _audioArmed ? Icons.stop_circle_rounded : Icons.mic_none_rounded,
                label: _audioArmed ? l10n.t('sos_stop_audio') : l10n.t('sos_record_audio'),
                danger: _audioArmed,
                onTap: _busy ? null : _toggleAudio,
              ),
              _ControlChip(
                icon: _surveillance ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                label: _surveillance ? l10n.t('sos_stop_surveillance') : l10n.t('sos_surveillance_10s'),
                danger: _surveillance,
                onTap: _toggleSurveillance,
              ),
              _ControlChip(icon: Icons.campaign_rounded, label: l10n.t('sos_instruction'), onTap: _openInstructions),
              _ControlChip(icon: Icons.call_rounded, label: l10n.t('sos_audio_call'), onTap: _callVictim),
            ]),
          ),
          // ── Onglets ──
          Container(
            decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: SC.line), bottom: BorderSide(color: SC.line))),
            child: TabBar(
              labelColor: SC.green,
              unselectedLabelColor: SC.muted,
              indicatorColor: SC.green,
              indicatorWeight: 3,
              labelStyle: sosT(12.5, w: FontWeight.w800),
              unselectedLabelStyle: sosT(12.5, w: FontWeight.w600),
              tabs: [Tab(text: l10n.t('sos_tab_evidence')), Tab(text: l10n.t('sos_tab_journal'))],
            ),
          ),
          Expanded(child: TabBarView(children: [_buildEvidenceTab(l10n), _buildJournalTab(l10n)])),
        ]),
      ),
    );
  }

  Widget _buildEvidenceTab(AppLocalizations l10n) {
    if (_evidence.isEmpty) {
      return Center(child: Padding(padding: const EdgeInsets.all(24), child: SosEmpty(l10n.t('sos_no_evidence'), icon: Icons.photo_library_outlined)));
    }
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 0.85),
      itemCount: _evidence.length,
      itemBuilder: (_, i) {
        final e = _evidence[i];
        final isPhoto = e.type == 'EVIDENCE_PHOTO';
        final validUrl = SosU.isValidUrl(e.url);

        return Semantics(
          button: true,
          label: '${e.type.replaceAll('EVIDENCE_', '')} ${l10n.t('sos_evidence')}',
          child: Material(
            color: Colors.white,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kSR), side: const BorderSide(color: SC.line)),
            child: InkWell(
              onTap: () async {
                if (!validUrl || e.url == null) return;
                HapticFeedback.lightImpact();
                if (isPhoto) {
                  showFullscreenImageViewer(context, url: e.url!);
                } else {
                  await launchUrl(Uri.parse(e.url!), mode: LaunchMode.externalApplication);
                }
              },
              child: Column(children: [
                Expanded(
                  child: isPhoto && validUrl
                      ? CachedNetworkImageSafe(url: e.url!)
                      : Center(
                          child: Icon(
                            e.type == 'EVIDENCE_VIDEO' ? Icons.videocam_rounded : (e.type == 'EVIDENCE_AUDIO' ? Icons.audiotrack_rounded : Icons.insert_drive_file_rounded),
                            color: SC.green,
                            size: 30,
                          ),
                        ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                  decoration: const BoxDecoration(color: SC.greenSoft, border: Border(top: BorderSide(color: SC.line))),
                  child: Text(
                    e.posted ? '✓ ${l10n.t('sos_group')}' : (e.error ?? e.type.replaceAll('EVIDENCE_', '')),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: sosT(9.5, w: FontWeight.w800, c: e.posted ? SC.green : SC.muted),
                  ),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }

  Widget _buildJournalTab(AppLocalizations l10n) {
    if (_journal.isEmpty) {
      return Center(child: Padding(padding: const EdgeInsets.all(24), child: SosEmpty(l10n.t('sos_journal_empty'), icon: Icons.history_rounded)));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: _journal.length,
      separatorBuilder: (_, __) => const Divider(color: SC.line, height: 1),
      itemBuilder: (_, i) {
        final r = _journal[i];
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 62, child: Text(_fmtClock(r.at), style: sosT(11, w: FontWeight.w700, c: SC.muted))),
            Container(width: 7, height: 7, margin: const EdgeInsets.only(top: 4, right: 10), color: r.type.startsWith('EVIDENCE') ? SC.green : SC.red),
            Expanded(child: Text(_journalLabel(r, l10n), style: sosT(12.5, w: FontWeight.w600, h: 1.3))),
          ]),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Image sûre (validation URL + placeholder + erreur)
// ═══════════════════════════════════════════════════════════════════════════
class CachedNetworkImageSafe extends StatelessWidget {
  const CachedNetworkImageSafe({super.key, required this.url});
  final String url;

  @override
  Widget build(BuildContext context) {
    if (!SosU.isValidUrl(url)) {
      return const Center(child: Icon(Icons.broken_image_rounded, color: SC.faint, size: 38));
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      width: double.infinity,
      loadingBuilder: (_, child, progress) {
        if (progress == null) return child;
        return const Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: SC.green)));
      },
      errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.broken_image_rounded, color: SC.faint, size: 38)),
    );
  }
}

// ═══ Bouton de commande carré ═══
class _ControlChip extends StatelessWidget {
  const _ControlChip({required this.icon, required this.label, this.onTap, this.danger = false});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final fg = danger ? Colors.white : (enabled ? SC.green : SC.faint);
    return Semantics(
      button: true,
      label: label,
      enabled: enabled,
      child: Material(
        color: danger ? SC.red : (enabled ? Colors.white : SC.disabled),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kSRs), side: BorderSide(color: danger ? SC.red : (enabled ? SC.green.withValues(alpha: 0.45) : SC.disabled))),
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  onTap!();
                },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 17, color: fg),
              const SizedBox(width: 6),
              Text(label, style: sosT(12, w: FontWeight.w800, c: danger ? Colors.white : (enabled ? SC.text : SC.faint))),
            ]),
          ),
        ),
      ),
    );
  }
}
