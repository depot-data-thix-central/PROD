// lib/presentation/chat/call/call_page.dart
//
// ============================================================================
// CALL PAGE — v4.0
// ============================================================================
// NEW v4.0 : design mûr (verre dépoli, barre de contrôles), mode PRIVÉ /
//            NORMAL, bascule audio ↔ vidéo dans les deux sens, partage
//            d'écran (ma caméra en petit cercle), appels de groupe
//            (grille adaptative, qui parle, vidéo par participant),
//            menu « Plus » (privé, audio seul, caméra, inviter, signaler).
// Hérite v3.2 : statuts réseau, invitation, fermeture auto sur erreur.
// ============================================================================

import 'dart:async';
import 'dart:ui' show ImageFilter;
import 'dart:math' as math;
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:thix_id/core/theme/thix_design_policy.dart';
import 'package:thix_id/l10n/app_localizations.dart';
import 'package:thix_id/models/chat/call_status.dart';
import 'package:thix_id/presentation/chat/call/call_ui_state.dart';
import 'package:thix_id/presentation/chat/call/providers/call_provider.dart';
import 'package:thix_id/services/chat/call_service.dart';
import 'package:thix_id/presentation/chat/providers/chat_providers.dart'
    show supabaseClientProvider, supabaseUserIdProvider;

const double _kPipWidth = 100.0;
const double _kPipHeight = 150.0;
const double _kBubble = 96.0;
const Duration _kAutoCloseDelay = Duration(seconds: 4);
const Duration _kSlowConnectDelay = Duration(seconds: 12);
const Color _kPrivateColor = Color(0xFF1B8F5A);

String _t(AppLocalizations l10n, String key, String fallback) {
  try {
    final v = l10n.t(key);
    if (v.trim().isEmpty || v == key) return fallback;
    return v;
  } catch (_) {
    return fallback;
  }
}

enum _Mode { avatar, single, group, remoteShare, localShare }

class CallPage extends ConsumerStatefulWidget {
  const CallPage({super.key});

  @override
  ConsumerState<CallPage> createState() => _CallPageState();
}

class _CallPageState extends ConsumerState<CallPage> {
  late final CallMediaService _media;
  late final Listenable _mediaChanges;
  Timer? _autoCloseTimer;
  Timer? _slowTimer;
  bool _isHangingUp = false;
  bool _closed = false;
  bool _errorShown = false;
  bool _slowConnect = false;
  Offset _pipPosition = const Offset(16, 120);
  Offset? _bubble;

  @override
  void initState() {
    super.initState();
    _media = ref.read(callMediaServiceProvider);
    markCallPageOpened();

    _mediaChanges = Listenable.merge([
      _media.reconnecting,
      _media.remoteWeak,
      _media.networkQuality,
      _media.privateMode,
      _media.privateByPeer,
      _media.speakerOn,
      _media.localVideoOn,
      _media.audioOnly,
      _media.screenSharing,
      _media.remoteVideoUids,
      _media.speakingUids,
      _media.remoteSharers,
    ]);
    _mediaChanges.addListener(_onMediaChanged);

    _slowTimer = Timer(_kSlowConnectDelay, () {
      if (!mounted) return;
      setState(() => _slowConnect = true);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final s = ref.read(callProvider);
      if (s.status == CallStatus.failed) _handleCallError(s.error);
    });
  }

  @override
  void dispose() {
    _mediaChanges.removeListener(_onMediaChanged);
    _slowTimer?.cancel();
    _autoCloseTimer?.cancel();
    markCallPageClosed();
    super.dispose();
  }

  void _onMediaChanged() {
    if (mounted) setState(() {});
  }

  // ── Navigation / erreurs ────────────────────────────────────────────
  void _closePage() {
    if (_closed || !mounted) return;
    _closed = true;
    _autoCloseTimer?.cancel();

    final route = ModalRoute.of(context);
    if (route == null || !route.isActive) return;
    final nav = Navigator.of(context);
    if (route.isCurrent) {
      nav.pop();
    } else {
      nav.removeRoute(route);
    }
  }

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? ThixPolicy.danger : null,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _handleCallError(String? error) {
    if (_errorShown || !mounted) return;
    _errorShown = true;

    final l10n = AppLocalizations.of(context);
    final message = error ?? _t(l10n, 'call_error_generic', 'Une erreur est survenue');
    HapticFeedback.heavyImpact();
    _snack(message, error: true);

    _autoCloseTimer?.cancel();
    _autoCloseTimer = Timer(_kAutoCloseDelay, _closePage);
  }

  // ── Helpers ─────────────────────────────────────────────────────────
  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final h = d.inHours;
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  List<int> _remotes(CallState state) {
    if (state.isGroup) return state.remoteUids;
    final r = state.remoteUid;
    return r == null ? const <int>[] : <int>[r];
  }

  String _getStatusLabel(CallState state, AppLocalizations l10n) {
    final calling = _t(l10n, 'call_status_calling', 'Appel en cours…');
    final connecting = _t(l10n, 'call_status_connecting', 'Connexion…');
    final slow = _t(l10n, 'call_status_slow', 'Connexion lente… patientez');

    switch (state.status) {
      case CallStatus.idle:
      case CallStatus.ringing:
        if (state.isCaller) return calling;
        return _slowConnect ? slow : connecting;
      case CallStatus.accepted:
        return _slowConnect ? slow : connecting;
      case CallStatus.ongoing:
        final time = _formatDuration(state.duration);
        final count = _remotes(state).length + 1;
        final base =
            (state.isGroup && count > 2) ? '$count participants · $time' : time;
        if (_media.reconnecting.value) {
          return _t(l10n, 'call_status_reconnecting', 'Reconnexion…');
        }
        if (_media.remoteWeak.value) {
          return '${_t(l10n, 'call_status_remote_weak', 'Connexion instable')} · $time';
        }
        return base;
      case CallStatus.busy:
        return _t(l10n, 'call_status_busy', 'Occupé');
      case CallStatus.failed:
        return _t(l10n, 'call_status_failed', 'Échec de l\'appel');
      default:
        return state.status.label;
    }
  }

  // ── Actions ─────────────────────────────────────────────────────────
  Future<void> _hangUp() async {
    if (_isHangingUp) return;
    setState(() => _isHangingUp = true);
    HapticFeedback.mediumImpact();

    try {
      if (_media.screenSharing.value) await _media.stopScreenShare();
      await ref.read(callProvider.notifier).hangUp();
    } catch (_) {}
    _closePage();
  }

  void _toggleMute() {
    HapticFeedback.selectionClick();
    ref.read(callProvider.notifier).toggleMute();
  }

  Future<void> _toggleVideo() async {
    HapticFeedback.selectionClick();
    final turnOn = !_media.localVideoOn.value;
    final ok = await _media.setLocalVideo(turnOn);
    if (!ok && mounted) {
      _snack(turnOn
          ? 'Impossible d\'activer la caméra (autorisation requise).'
          : 'Impossible de couper la caméra.');
    }
  }

  void _switchCamera() {
    HapticFeedback.selectionClick();
    _media.switchCamera();
  }

  void _toggleSpeaker() {
    HapticFeedback.selectionClick();
    if (_media.isPrivate) {
      _snack('Haut-parleur désactivé en mode privé.');
      return;
    }
    _media.setSpeaker(!_media.speakerOn.value);
  }

  Future<void> _toggleShare() async {
    HapticFeedback.selectionClick();
    if (kIsWeb) {
      _snack('Le partage d\'écran n\'est pas disponible sur le web.');
      return;
    }
    if (_media.screenSharing.value) {
      await _media.stopScreenShare();
      return;
    }
    final ok = await _media.startScreenShare();
        if (!ok) {
      final why = _media.lastShareError;
      _snack(why.isEmpty
          ? 'Impossible de démarrer le partage d\'écran.'
          : 'Partage impossible : $why', error: true);
        }
  }

  Future<void> _togglePrivate() async {
    HapticFeedback.selectionClick();
    final next = !_media.privateMode.value;
    await _media.setPrivateMode(next);
    _snack(next
        ? 'Mode privé : haut-parleur coupé et captures bloquées, aussi chez votre interlocuteur.'
        : 'Mode normal.');
  }

  Future<void> _toggleAudioOnly() async {
    HapticFeedback.selectionClick();
    await _media.setAudioOnly(!_media.audioOnly.value);
  }

  void _minimize() {
    HapticFeedback.selectionClick();
    Navigator.maybePop(context);
  }

  // ── Invitation ──────────────────────────────────────────────────────
  void _inviteParticipant() {
    HapticFeedback.selectionClick();
    final state = ref.read(callProvider);
    final channel = state.channelName;
    if (channel == null || channel.isEmpty || !state.isActive) return;

    final callType =
        (_media.localVideoOn.value || state.isVideo) ? 'video' : 'audio';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _InviteParticipantSheet(
        channelName: channel,
        callType: callType,
        onInvited: (userId, name) {
          final notifier = ref.read(callProvider.notifier);
          notifier.addInvitedUser(userId);
          notifier.promoteToGroup();

          Navigator.pop(ctx);
          _snack('$name a été invité à rejoindre l\'appel.');
        },
      ),
    );
  }

  // ── Signalement ─────────────────────────────────────────────────────
  void _openReport() {
    final state = ref.read(callProvider);
    const reasons = [
      'Harcèlement ou insultes',
      'Contenu inapproprié',
      'Arnaque ou fraude',
      'Enregistrement non autorisé',
      'Autre',
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SheetShell(
        title: 'Signaler cet appel',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final r in reasons)
              ListTile(
                leading: const Icon(Icons.flag_outlined, color: Colors.orange),
                title: Text(r),
                onTap: () {
                  Navigator.pop(ctx);
                  _sendReport(state.channelName, r);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendReport(String? channel, String reason) async {
    try {
      final db = ref.read(supabaseClientProvider);
      await db.from('call_reports').insert({
        'channel_name': channel,
        'reporter_id': ref.read(supabaseUserIdProvider),
        'reason': reason,
      });
      _snack('Signalement envoyé. Merci.');
    } catch (e) {
      debugPrint('[CallPage] ❌ Report failed: $e');
      _snack('Impossible d\'envoyer le signalement.', error: true);
    }
  }

  // ── Menu « Plus » ───────────────────────────────────────────────────
  void _openMore() {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _MoreSheet(
        media: _media,
        onTogglePrivate: _togglePrivate,
        onToggleAudioOnly: _toggleAudioOnly,
        onSwitchCamera: () {
          Navigator.pop(ctx);
          _switchCamera();
        },
        onInvite: () {
          Navigator.pop(ctx);
          _inviteParticipant();
        },
        onMinimize: () {
          Navigator.pop(ctx);
          _minimize();
        },
        onReport: () {
          Navigator.pop(ctx);
          _openReport();
        },
      ),
    );
  }

  // ── BUILD ───────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    ref.listen<CallState>(callProvider, (prev, next) {
      if (!mounted) return;
      if (next.status == CallStatus.failed && prev?.status != CallStatus.failed) {
        _handleCallError(next.error);
      } else if (next.status == CallStatus.idle &&
          prev != null &&
          prev.status != CallStatus.idle) {
        _closePage();
      }
    });

    final state = ref.watch(callProvider);
    final engine = _media.engine;
    final channelId = state.channelName;
    final hasChannel = channelId != null && channelId.isNotEmpty;
    final ready = engine != null && hasChannel;
    final size = MediaQuery.of(context).size;

    final remotes = _remotes(state);
    final remoteVideos = _media.remoteVideoUids.value;
    final sharers = _media.remoteSharers.value;
    final sharerUid = sharers.isEmpty ? null : sharers.first;
    final localVideo = _media.localVideoOn.value && engine != null;
    final sharing = _media.screenSharing.value;

    _Mode mode;
    if (sharerUid != null && ready) {
      mode = _Mode.remoteShare;
    } else if (sharing) {
      mode = _Mode.localShare;
    } else if (remotes.length > 1) {
      mode = _Mode.group;
    } else if (remotes.length == 1 && remoteVideos.contains(remotes.first) && ready) {
      mode = _Mode.single;
    } else {
      mode = _Mode.avatar;
    }

    final hasAnyVideo = localVideo || remoteVideos.isNotEmpty;
    final statusLabel = _getStatusLabel(state, l10n);
    final displayName = remotes.length > 1
        ? 'Appel de groupe (${remotes.length + 1})'
        : (state.remoteName ?? _t(l10n, 'call_unknown_contact', 'Contact inconnu'));

    final showPip = localVideo &&
        (mode == _Mode.single || mode == _Mode.avatar || mode == _Mode.remoteShare);

    return Scaffold(
      backgroundColor: ThixPolicy.primaryDeep,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              ThixPolicy.primaryDeep,
              ThixPolicy.primary.withOpacity(0.85),
              ThixPolicy.primaryDeep,
            ],
            stops: const [0.0, 0.55, 1.0],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              _buildMain(mode, state, engine, remotes, sharerUid, size, l10n),

              // Dégradés de lisibilité
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withOpacity(0.35),
                          Colors.transparent,
                          Colors.transparent,
                          Colors.black.withOpacity(0.55),
                        ],
                        stops: const [0.0, 0.25, 0.65, 1.0],
                      ),
                    ),
                  ),
                ),
              ),

              _buildHeader(displayName, statusLabel, hasAnyVideo),

              if (showPip && engine != null) _buildPip(engine, size),

              _buildControls(state),
            ],
          ),
        ),
      ),
    );
  }

  // ── Zone principale ─────────────────────────────────────────────────
  Widget _buildMain(
    _Mode mode,
    CallState state,
    RtcEngine? engine,
    List<int> remotes,
    int? sharerUid,
    Size size,
    AppLocalizations l10n,
  ) {
    switch (mode) {
      case _Mode.remoteShare:
        return _buildRemoteShare(state, engine!, sharerUid!, size);
      case _Mode.localShare:
        return _buildLocalShare(state, engine, size);
      case _Mode.group:
        return _buildGroupGrid(state, engine, remotes);
      case _Mode.single:
        final uid = remotes.first;
        return Positioned.fill(
          child: RepaintBoundary(
            child: AgoraVideoView(
              key: ValueKey('remote_single_$uid'),
              controller: VideoViewController.remote(
                rtcEngine: engine!,
                canvas: VideoCanvas(uid: uid),
                connection: RtcConnection(channelId: state.channelName!),
              ),
            ),
          ),
        );
      case _Mode.avatar:
        return _buildAvatarCenter(state, l10n);
    }
  }

  Widget _buildAvatarCenter(CallState state, AppLocalizations l10n) {
    final name =
        state.remoteName ?? _t(l10n, 'call_unknown_contact', 'Contact inconnu');
    final speaking = _media.speakingUids.value.isNotEmpty;

    return Positioned.fill(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 120),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: speaking
                        ? Colors.greenAccent.withOpacity(0.9)
                        : Colors.white.withOpacity(0.15),
                    width: 3,
                  ),
                ),
                child: _AvatarCircle(
                    url: state.remoteAvatar, name: name, size: 132),
              ),
              const SizedBox(height: 22),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _GlassChip(
                child: Text(
                  _getStatusLabel(state, l10n),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Un participant partage son écran : plein écran + cercle du présentateur
  Widget _buildRemoteShare(CallState state, RtcEngine engine, int uid, Size size) {
    final peer = state.peers[uid];
    final name = peer?.name ?? state.remoteName ?? 'Participant';
    final avatar = peer?.avatarUrl ?? state.remoteAvatar;
    final speaking = _media.speakingUids.value.contains(uid);

    return Positioned.fill(
      child: Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.only(top: 118, bottom: 235),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  color: Colors.black,
                  child: AgoraVideoView(
                    key: ValueKey('remote_share_$uid'),
                    controller: VideoViewController.remote(
                      rtcEngine: engine,
                      canvas: VideoCanvas(
                          uid: uid, renderMode: RenderModeType.renderModeFit),
                      connection: RtcConnection(channelId: state.channelName!),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 122,
            left: 12,
            child: _GlassChip(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.screen_share_rounded,
                    color: Colors.white, size: 16),
                const SizedBox(width: 6),
                Text('$name partage son écran',
                    style: const TextStyle(color: Colors.white, fontSize: 12)),
              ]),
            ),
          ),
          _buildBubble(
            size,
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: speaking ? Colors.greenAccent : Colors.white,
                  width: 3,
                ),
              ),
              child: ClipOval(
                  child: _AvatarCircle(url: avatar, name: name, size: _kBubble)),
            ),
          ),
        ],
      ),
    );
  }

  // Je partage mon écran : panneau + ma caméra en petit cercle
  Widget _buildLocalShare(CallState state, RtcEngine? engine, Size size) {
    final cameraOn = _media.localVideoOn.value && engine != null;

    return Positioned.fill(
      child: Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 120),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.12),
                      ),
                      child: const Icon(Icons.screen_share_rounded,
                          color: Colors.white, size: 54),
                    ),
                    const SizedBox(height: 20),
                    const Text('Vous partagez votre écran',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text('Les participants voient votre écran en direct.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.75),
                            fontSize: 14)),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                          backgroundColor: ThixPolicy.danger),
                      onPressed: _toggleShare,
                      icon: const Icon(Icons.stop_screen_share_rounded),
                      label: const Text('Arrêter le partage'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          _buildBubble(
            size,
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
              ),
              child: ClipOval(
                child: cameraOn
                    ? AgoraVideoView(
                        key: const ValueKey('local_bubble'),
                        controller: VideoViewController(
                          rtcEngine: engine,
                          canvas: const VideoCanvas(uid: 0),
                        ),
                      )
                    : Container(
                        color: ThixPolicy.primary,
                        alignment: Alignment.center,
                        child: const Icon(Icons.person_rounded,
                            color: Colors.white, size: 44),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Appel de groupe : grille adaptative (moi inclus)
  Widget _buildGroupGrid(CallState state, RtcEngine? engine, List<int> remotes) {
    final uids = <int>[...remotes, 0]; // 0 = moi
    final n = uids.length;
    final cols = n <= 4 ? 2 : (n <= 9 ? 3 : 4);
    final rows = (n / cols).ceil();
    const gap = 8.0;

    return Positioned.fill(
      child: Padding(
        padding: const EdgeInsets.only(top: 118, bottom: 235, left: 12, right: 12),
        child: LayoutBuilder(
          builder: (context, c) {
            final tileW = (c.maxWidth - gap * (cols - 1)) / cols;
            final tileH =
                math.max(110.0, (c.maxHeight - gap * (rows - 1)) / rows);
            return GridView.builder(
              physics: const BouncingScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                crossAxisSpacing: gap,
                mainAxisSpacing: gap,
                childAspectRatio: tileW / tileH,
              ),
              itemCount: n,
              itemBuilder: (context, i) {
                final uid = uids[i];
                final isMe = uid == 0;
                final peer = isMe ? null : state.peers[uid];
                final hasVideo = isMe
                    ? (_media.localVideoOn.value && engine != null)
                    : (_media.remoteVideoUids.value.contains(uid) &&
                        engine != null &&
                        state.channelName != null);

                Widget? video;
                if (hasVideo) {
                  video = isMe
                      ? AgoraVideoView(
                          key: const ValueKey('local_tile'),
                          controller: VideoViewController(
                            rtcEngine: engine!,
                            canvas: const VideoCanvas(uid: 0),
                          ),
                        )
                      : AgoraVideoView(
                          key: ValueKey('remote_tile_$uid'),
                          controller: VideoViewController.remote(
                            rtcEngine: engine!,
                            canvas: VideoCanvas(uid: uid),
                            connection:
                                RtcConnection(channelId: state.channelName!),
                          ),
                        );
                }

                return _ParticipantTile(
                  name: isMe ? 'Vous' : (peer?.name ?? 'Participant'),
                  avatarUrl: isMe ? null : peer?.avatarUrl,
                  video: video,
                  speaking: _media.speakingUids.value.contains(uid),
                  isMe: isMe,
                  muted: isMe ? state.muted : false,
                );
              },
            );
          },
        ),
      ),
    );
  }

  // ── Cercle déplaçable (présentateur / ma caméra) ────────────────────
  Widget _buildBubble(Size size, Widget child) {
    final pos = _bubble ?? Offset(size.width - _kBubble - 20, size.height - 450);
    return Positioned(
      left: pos.dx,
      top: pos.dy,
      child: GestureDetector(
        onPanUpdate: (d) {
          setState(() {
            _bubble = Offset(
              (pos.dx + d.delta.dx)
                  .clamp(0.0, math.max(0.0, size.width - _kBubble))
                  .toDouble(),
              (pos.dy + d.delta.dy)
                  .clamp(90.0, math.max(90.0, size.height - _kBubble - 230))
                  .toDouble(),
            );
          });
        },
        child: Container(
          width: _kBubble,
          height: _kBubble,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.45),
                  blurRadius: 14,
                  spreadRadius: 1),
            ],
          ),
          child: child,
        ),
      ),
    );
  }

  // ── Ma caméra en incrustation ───────────────────────────────────────
  Widget _buildPip(RtcEngine engine, Size size) {
    return Positioned(
      left: _pipPosition.dx,
      top: _pipPosition.dy,
      child: GestureDetector(
        onPanUpdate: (d) {
          final maxX = (size.width - _kPipWidth).clamp(0.0, double.infinity).toDouble();
          final maxY =
              (size.height - _kPipHeight - 240).clamp(80.0, double.infinity).toDouble();
          setState(() {
            _pipPosition = Offset(
              (_pipPosition.dx + d.delta.dx).clamp(0.0, maxX).toDouble(),
              (_pipPosition.dy + d.delta.dy).clamp(80.0, maxY).toDouble(),
            );
          });
        },
        child: Container(
          width: _kPipWidth,
          height: _kPipHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.4),
                  blurRadius: 12,
                  spreadRadius: 2),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: AgoraVideoView(
                    key: const ValueKey('local_pip'),
                    controller: VideoViewController(
                      rtcEngine: engine,
                      canvas: const VideoCanvas(uid: 0),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 4,
                  left: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text('Vous',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w500)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── En-tête ─────────────────────────────────────────────────────────
  Widget _buildHeader(String displayName, String statusLabel, bool hasVideo) {
    final weak = _media.reconnecting.value || _media.networkQuality.value >= 4;
    final priv = _media.isPrivate;
    final byPeer = _media.privateByPeer.value && !_media.privateMode.value;

    return Positioned(
      top: 12,
      left: 14,
      right: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Semantics(
                button: true,
                label: 'Réduire l’appel',
                child: Material(
                  color: Colors.white.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: _minimize,
                    borderRadius: BorderRadius.circular(14),
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.keyboard_arrow_down_rounded,
                          color: Colors.white, size: 28),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        shadows: [Shadow(color: Colors.black26, blurRadius: 4)],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      statusLabel,
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.8), fontSize: 13),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: (hasVideo ? Colors.blue : Colors.green).withOpacity(0.85),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(hasVideo ? Icons.videocam_rounded : Icons.phone_rounded,
                        color: Colors.white, size: 16),
                    const SizedBox(width: 4),
                    Text(hasVideo ? 'Vidéo' : 'Audio',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              GestureDetector(
                onTap: byPeer ? null : _togglePrivate,
                child: _StatusPill(
                  icon: priv ? Icons.lock_rounded : Icons.lock_open_rounded,
                  label: priv
                      ? (byPeer ? 'Privé (imposé)' : 'Mode privé')
                      : 'Mode normal',
                  color: priv ? _kPrivateColor : Colors.white.withOpacity(0.18),
                ),
              ),
              if (weak)
                const _StatusPill(
                    icon: Icons.network_check_rounded,
                    label: 'Réseau faible',
                    color: Colors.deepOrange),
              if (_media.audioOnly.value)
                const _StatusPill(
                    icon: Icons.graphic_eq_rounded,
                    label: 'Audio seul',
                    color: Colors.blueGrey),
              if (_media.screenSharing.value)
                const _StatusPill(
                    icon: Icons.screen_share_rounded,
                    label: 'Partage en cours',
                    color: Colors.indigo),
            ],
          ),
        ],
      ),
    );
  }

  // ── Barre de contrôles ──────────────────────────────────────────────
  Widget _buildControls(CallState state) {
    final priv = _media.isPrivate;
    final speaker = _media.speakerOn.value && !priv;
    final video = _media.localVideoOn.value;
    final sharing = _media.screenSharing.value;

    return Positioned(
      left: 14,
      right: 14,
      bottom: 14,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                padding: const EdgeInsets.fromLTRB(8, 16, 8, 14),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.28),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.white.withOpacity(0.12)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CtrlButton(
                      icon: state.muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                      label: state.muted ? 'Muet' : 'Micro',
                      active: state.muted,
                      onTap: _toggleMute,
                    ),
                    _CtrlButton(
                      icon: video
                          ? Icons.videocam_rounded
                          : Icons.videocam_off_rounded,
                      label: 'Vidéo',
                      active: video,
                      onTap: _toggleVideo,
                    ),
                    _CtrlButton(
                      icon: sharing
                          ? Icons.stop_screen_share_rounded
                          : Icons.screen_share_rounded,
                      label: sharing ? 'Arrêter' : 'Partage',
                      active: sharing,
                      onTap: _toggleShare,
                    ),
                    _CtrlButton(
                      icon: priv
                          ? Icons.hearing_rounded
                          : (speaker
                              ? Icons.volume_up_rounded
                              : Icons.volume_down_rounded),
                      label: priv ? 'Écouteur' : 'Haut-parl.',
                      active: speaker,
                      dimmed: priv,
                      onTap: _toggleSpeaker,
                    ),
                    _CtrlButton(
                      icon: Icons.more_horiz_rounded,
                      label: 'Plus',
                      onTap: _openMore,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Semantics(
            button: true,
            label: 'Raccrocher',
            child: GestureDetector(
              onTap: _isHangingUp ? null : _hangUp,
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: ThixPolicy.danger,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                        color: ThixPolicy.danger.withOpacity(0.45),
                        blurRadius: 20,
                        offset: const Offset(0, 6)),
                  ],
                ),
                child: _isHangingUp
                    ? const Padding(
                        padding: EdgeInsets.all(22),
                        child: CircularProgressIndicator(
                            strokeWidth: 3, color: Colors.white),
                      )
                    : const Icon(Icons.call_end_rounded,
                        color: Colors.white, size: 34),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// WIDGETS
// ============================================================================

class _CtrlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final bool dimmed;
  final VoidCallback onTap;

  const _CtrlButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.dimmed = false,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: SizedBox(
        width: 62,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              color: active
                  ? Colors.white
                  : Colors.white.withOpacity(dimmed ? 0.08 : 0.16),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: SizedBox(
                  width: 54,
                  height: 54,
                  child: Icon(
                    icon,
                    size: 26,
                    color: active
                        ? ThixPolicy.primaryDeep
                        : Colors.white.withOpacity(dimmed ? 0.5 : 1),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: 11,
                  fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassChip extends StatelessWidget {
  final Widget child;
  const _GlassChip({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: child,
    );
  }
}

class _StatusPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _StatusPill({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.92),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 5),
          Text(label,
              style: const TextStyle(
                  color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _AvatarCircle extends StatelessWidget {
  final String? url;
  final String name;
  final double size;
  const _AvatarCircle({this.url, required this.name, required this.size});

  @override
  Widget build(BuildContext context) {
    final u = (url ?? '').trim();
    final valid = u.isNotEmpty &&
        (Uri.tryParse(u)?.hasAuthority ?? false) &&
        (u.startsWith('http://') || u.startsWith('https://'));
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: valid
            ? Image.network(
                u,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _fallback(initial),
              )
            : _fallback(initial),
      ),
    );
  }

  Widget _fallback(String initial) => Container(
        color: ThixPolicy.primary,
        alignment: Alignment.center,
        child: Text(initial,
            style: TextStyle(
                color: Colors.white,
                fontSize: size * 0.42,
                fontWeight: FontWeight.w800)),
      );
}

class _ParticipantTile extends StatelessWidget {
  final String name;
  final String? avatarUrl;
  final Widget? video;
  final bool speaking;
  final bool isMe;
  final bool muted;

  const _ParticipantTile({
    required this.name,
    required this.avatarUrl,
    required this.video,
    required this.speaking,
    required this.isMe,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: speaking ? Colors.greenAccent : Colors.white.withOpacity(0.10),
          width: speaking ? 3 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(color: Colors.white.withOpacity(0.10)),
            if (video != null)
              RepaintBoundary(child: video!)
            else
              Center(child: _AvatarCircle(url: avatarUrl, name: name, size: 64)),
            Positioned(
              left: 8,
              bottom: 8,
              right: 8,
              child: Row(
                children: [
                  Flexible(
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  if (muted) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                          color: Colors.orange, shape: BoxShape.circle),
                      child: const Icon(Icons.mic_off_rounded,
                          color: Colors.white, size: 12),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// FEUILLES (BOTTOM SHEETS)
// ============================================================================

class _SheetShell extends StatelessWidget {
  final String title;
  final Widget child;
  const _SheetShell({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: ThixPolicy.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: ThixPolicy.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  title,
                  style: ThixPolicy.titleStyle
                      .copyWith(fontWeight: FontWeight.w800, fontSize: 20),
                ),
              ),
            ),
            child,
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _MoreSheet extends StatelessWidget {
  final CallMediaService media;
  final VoidCallback onTogglePrivate;
  final VoidCallback onToggleAudioOnly;
  final VoidCallback onSwitchCamera;
  final VoidCallback onInvite;
  final VoidCallback onMinimize;
  final VoidCallback onReport;

  const _MoreSheet({
    required this.media,
    required this.onTogglePrivate,
    required this.onToggleAudioOnly,
    required this.onSwitchCamera,
    required this.onInvite,
    required this.onMinimize,
    required this.onReport,
  });

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      title: 'Options de l\'appel',
      child: AnimatedBuilder(
        animation: Listenable.merge([
          media.privateMode,
          media.privateByPeer,
          media.audioOnly,
          media.localVideoOn,
        ]),
        builder: (context, _) {
          final byPeer = media.privateByPeer.value && !media.privateMode.value;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                secondary: Icon(Icons.lock_rounded,
                    color: media.isPrivate ? _kPrivateColor : ThixPolicy.textMuted),
                title: const Text('Mode privé',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(
                  byPeer
                      ? 'Imposé par votre interlocuteur'
                      : 'Pas de haut-parleur, captures d\'écran bloquées (vous et l\'autre)',
                  style: const TextStyle(fontSize: 12),
                ),
                value: media.privateMode.value,
                onChanged: (_) => onTogglePrivate(),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.graphic_eq_rounded),
                title: const Text('Audio seul',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text(
                    'Coupe votre caméra et la vidéo reçue (économise les données)',
                    style: TextStyle(fontSize: 12)),
                value: media.audioOnly.value,
                onChanged: (_) => onToggleAudioOnly(),
              ),
              if (media.localVideoOn.value)
                ListTile(
                  leading: const Icon(Icons.cameraswitch_rounded),
                  title: const Text('Changer de caméra',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  onTap: onSwitchCamera,
                ),
              ListTile(
                leading: const Icon(Icons.person_add_alt_1_rounded),
                title: const Text('Ajouter un participant',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: onInvite,
              ),
              ListTile(
                leading: const Icon(Icons.picture_in_picture_alt_rounded),
                title: const Text('Réduire l\'appel',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: onMinimize,
              ),
              ListTile(
                leading: const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                title: const Text('Signaler',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: Colors.orange)),
                onTap: onReport,
              ),
            ],
          );
        },
      ),
    );
  }
}

// ============================================================================
// MODALE D'INVITATION
// ============================================================================

class _InviteParticipantSheet extends ConsumerStatefulWidget {
  final String channelName;
  final String callType; // 'audio' | 'video'
  final void Function(String userId, String name) onInvited;

  const _InviteParticipantSheet({
    required this.channelName,
    required this.callType,
    required this.onInvited,
  });

  @override
  ConsumerState<_InviteParticipantSheet> createState() =>
      _InviteParticipantSheetState();
}

class _InviteParticipantSheetState
    extends ConsumerState<_InviteParticipantSheet> {
  final _ctrl = TextEditingController();
  List<Map<String, dynamic>> _results = [];
  bool _loading = false;
  Timer? _searchDebounce;
  String? _invitingId;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  SupabaseClient get _db => ref.read(supabaseClientProvider);
  String? get _myId => ref.read(supabaseUserIdProvider);

  Future<void> _search(String q) async {
    final query = q.trim().toLowerCase();
    final myId = _myId;
    if (myId == null || myId.isEmpty) return;

    setState(() => _loading = true);

    try {
      final rows = await _db
          .from('connections')
          .select('user1_id, user2_id')
          .or('user1_id.eq.$myId,user2_id.eq.$myId');

      final peerIds = <String>{};
      for (final r in (rows as List)) {
        final m = Map<String, dynamic>.from(r as Map);
        final u1 = '${m['user1_id']}';
        final u2 = '${m['user2_id']}';
        if (u1 == myId && u2.isNotEmpty) peerIds.add(u2);
        if (u2 == myId && u1.isNotEmpty) peerIds.add(u1);
      }

      if (peerIds.isEmpty) {
        if (mounted) setState(() { _results = []; _loading = false; });
        return;
      }

      final profiles = await _db
          .from('profiles')
          .select('id, display_name, full_name, avatar_url')
          .inFilter('id', peerIds.toList());

      var list = (profiles as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      if (query.isNotEmpty) {
        list = list.where((p) {
          final name = '${p['display_name'] ?? p['full_name'] ?? ''}'.toLowerCase();
          return name.contains(query);
        }).toList();
      }

      if (mounted) {
        setState(() {
          _results = list;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('[InviteSheet] ❌ Search failed: $e');
      if (mounted) setState(() { _results = []; _loading = false; });
    }
  }

  void _debouncedSearch(String q) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () => _search(q));
  }

  Future<void> _sendInvite(String userId, String name) async {
    if (_invitingId != null) return;
    setState(() => _invitingId = userId);

    try {
      await _db.from('call_invites').insert({
        'channel_name': widget.channelName,
        'caller_id': _myId,
        'callee_id': userId,
        'status': 'ringing',
        'call_type': widget.callType,
        'is_group': true,
      });

      widget.onInvited(userId, name);
    } catch (e) {
      debugPrint('[InviteSheet] ❌ Invite failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur lors de l\'invitation')),
        );
      }
    } finally {
      if (mounted) setState(() => _invitingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: ThixPolicy.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: ThixPolicy.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              child: Text(
                'Ajouter à l\'appel',
                style: ThixPolicy.titleStyle.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: TextField(
                controller: _ctrl,
                autofocus: true,
                onChanged: _debouncedSearch,
                decoration: InputDecoration(
                  hintText: 'Rechercher un contact...',
                  prefixIcon:
                      Icon(Icons.search_rounded, color: ThixPolicy.textMuted),
                  filled: true,
                  fillColor: ThixPolicy.surfaceSoft,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            if (_loading) const LinearProgressIndicator(),
            Expanded(
              child: _results.isEmpty && !_loading
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.people_outline_rounded,
                              size: 64,
                              color: ThixPolicy.textMuted.withOpacity(0.4)),
                          const SizedBox(height: 16),
                          Text(
                            'Aucun contact trouvé',
                            style: ThixPolicy.bodyStyle.copyWith(
                              color: ThixPolicy.textMuted,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      itemCount: _results.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1, indent: 72),
                      itemBuilder: (context, i) {
                        final p = _results[i];
                        final id = '${p['id'] ?? ''}';
                        final name =
                            '${p['display_name'] ?? p['full_name'] ?? 'Contact'}';
                        final avatar = p['avatar_url']?.toString();
                        final isInviting = _invitingId == id;

                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: ThixPolicy.surfaceSoft,
                            backgroundImage: avatar != null && avatar.isNotEmpty
                                ? NetworkImage(avatar)
                                : null,
                            child: avatar == null || avatar.isEmpty
                                ? Text(
                                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  )
                                : null,
                          ),
                          title: Text(name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          trailing: isInviting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : IconButton(
                                  icon: const Icon(Icons.person_add_alt_1,
                                      color: ThixPolicy.primary),
                                  onPressed: () => _sendInvite(id, name),
                                  tooltip: 'Inviter',
                                ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
