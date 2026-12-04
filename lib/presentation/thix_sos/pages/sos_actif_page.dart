/// THIX SOS — Écran SOS EN COURS
/// ✅ Charte CAF claire · angles droits · logique inchangée
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:thix_id/l10n/app_localizations.dart';
import 'package:thix_id/models/chat/chat_conversation.dart';
import 'package:thix_id/nav.dart';

import '../models/sos_models.dart';
import '../providers/sos_providers.dart';
import '../sos_ui.dart';
import '../thix_sos_screen.dart';
import 'chambre_crise_page.dart';

const Duration _kCancelThrottle = Duration(seconds: 3);
const int _kPinLength = 6;

bool _isValidPin(String pin) => RegExp(r'^\d{4,6}$').hasMatch(pin);

class SosActifPage extends ConsumerStatefulWidget {
  const SosActifPage({super.key, required this.incidentId});
  final String incidentId;

  @override
  ConsumerState<SosActifPage> createState() => _SosActifPageState();
}

class _SosActifPageState extends ConsumerState<SosActifPage> with WidgetsBindingObserver {
  Timer? _uiTimer;
  Duration _elapsed = Duration.zero;

  int _escalationCircle = 1;
  int _escalationLeft = 0;
  DateTime? _lastCancel;
  bool _isCancelling = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _uiTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final incident = ref.read(sosIncidentProvider(widget.incidentId)).valueOrNull;
      if (incident != null) {
        final d = DateTime.now().difference(incident.startedAt);
        setState(() => _elapsed = d.isNegative ? Duration.zero : d);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(sosHeartbeatControllerProvider.notifier).start(widget.incidentId);

      final escalation = ref.read(sosEscalationProvider);
      escalation.onTick = (circle, left) {
        if (mounted) {
          setState(() {
            _escalationCircle = circle;
            _escalationLeft = left;
          });
        }
      };
      escalation.onEvent = (msg) {
        if (mounted) {
          HapticFeedback.selectionClick();
          sosSnack(context, msg, color: SC.green);
        }
      };
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('[SosActif] 🔄 lifecycle: ${state.name}');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _uiTimer?.cancel();
    try {
      final escalation = ref.read(sosEscalationProvider);
      escalation.onTick = null;
      escalation.onEvent = null;
    } catch (_) {}
    super.dispose();
  }

  String get _elapsedLabel {
    final h = _elapsed.inHours.toString().padLeft(2, '0');
    final m = (_elapsed.inMinutes % 60).toString().padLeft(2, '0');
    final s = (_elapsed.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  Future<void> _cancelSos(SosIncident incident) async {
    if (_isCancelling) return;
    final now = DateTime.now();
    if (_lastCancel != null && now.difference(_lastCancel!) < _kCancelThrottle) {
      debugPrint('[SosActif] ⚠️ Cancel throttled');
      return;
    }
    _lastCancel = now;
    HapticFeedback.mediumImpact();

    final l10n = AppLocalizations.of(context);
    final pin = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _PinDialog(),
    );
    if (pin == null || pin.isEmpty || !mounted) return;

    if (!_isValidPin(pin)) {
      sosSnack(context, l10n.t('sos_pin_invalid'), color: SC.amber);
      return;
    }

    setState(() => _isCancelling = true);
    try {
      final ok = await ref.read(sosResolveProvider.notifier).cancel(incident.id);
      if (!mounted) return;
      if (ok) {
        HapticFeedback.heavyImpact();
        sosSnack(context, l10n.t('sos_cancelled'), color: SC.green);
        Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const ThixSosScreen()), (_) => false);
      } else {
        HapticFeedback.lightImpact();
        sosSnack(context, l10n.t('sos_cancel_failed'), color: SC.red);
      }
    } catch (e) {
      debugPrint('[SosActif] ❌ Cancel error: $e');
      if (mounted) sosSnack(context, SosU.friendlyError(e, l10n), color: SC.red);
    } finally {
      if (mounted) setState(() => _isCancelling = false);
    }
  }

  void _openChat(SosIncident incident) {
    final l10n = AppLocalizations.of(context);
    final convId = incident.chatConversationId;
    if (convId == null || convId.isEmpty) {
      sosSnack(context, l10n.t('sos_chat_not_ready'), color: SC.amber);
      return;
    }
    HapticFeedback.mediumImpact();
    context.push(
      AppRoutes.chatDetail(convId),
      extra: ChatConversation(
        id: convId,
        isGroup: true,
        groupName: 'THIX CHAT ${incident.publicId}',
        participantIds: const [],
        updatedAt: DateTime.now(),
      ),
    );
  }

  void _openCrisisRoom(SosIncident incident) {
    HapticFeedback.mediumImpact();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ChambreCrisePage(incidentId: incident.id, conversationId: incident.chatConversationId)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final incidentAsync = ref.watch(sosIncidentProvider(widget.incidentId));
    final contactsAsync = ref.watch(sosContactsProvider);

    return SosScaffold(
      body: incidentAsync.when(
        loading: () => const SosSkeleton(),
        error: (e, stack) {
          debugPrint('[SosActif] ❌ Load error: $e');
          return SafeArea(child: SosErrorState(message: SosU.friendlyError(e, l10n), onRetry: () => ref.invalidate(sosIncidentProvider(widget.incidentId))));
        },
        data: (incident) {
          if (incident == null) {
            return SafeArea(child: SosErrorState(message: l10n.t('sos_incident_not_found'), onRetry: () => ref.invalidate(sosIncidentProvider(widget.incidentId))));
          }

          final circleContacts = contactsAsync.maybeWhen(
            data: (all) => all.where((c) => c.circle == incident.activeCircle).toList(),
            orElse: () => <SosContact>[],
          );

          return Column(children: [
            _Header(publicId: incident.publicId, elapsed: _elapsedLabel),
            Expanded(
              child: RefreshIndicator(
                color: SC.red,
                backgroundColor: Colors.white,
                onRefresh: () async {
                  ref.invalidate(sosIncidentProvider(widget.incidentId));
                  ref.invalidate(sosContactsProvider);
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + MediaQuery.of(context).padding.bottom),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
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
                      Expanded(child: SosStatTile(icon: Icons.cloud_done_rounded, label: l10n.t('sos_status_backup'), value: l10n.t('sos_status_active'), active: true)),
                    ]),
                    const SizedBox(height: 22),

                    SosSection(l10n.t('sos_auto_call_in_progress')),
                    const SizedBox(height: 8),
                    Text('${l10n.t('sos_circle')} ${incident.activeCircle} – ${incident.status.labelFr}', style: sosT(14, w: FontWeight.w800, c: SC.green)),
                    if (_escalationLeft > 0) ...[
                      const SizedBox(height: 4),
                      Text('${l10n.t('sos_circle')} $_escalationCircle — ${l10n.t('sos_next_in')} ${_escalationLeft}s', style: sosT(12, w: FontWeight.w600, c: SC.muted)),
                    ],
                    const SizedBox(height: 12),

                    if (circleContacts.isEmpty)
                      _EmptyContacts(l10n: l10n)
                    else
                      ...circleContacts.map((c) => _ContactCallTile(contact: c)),

                    const SizedBox(height: 22),
                    SosSection(l10n.t('sos_section_location')),
                    const SizedBox(height: 10),
                    _LocationCard(incident: incident),
                    const SizedBox(height: 22),

                    _ActionBar(
                      title: l10n.t('sos_chat_sos'),
                      subtitle: l10n.t('sos_open_urgent_chat'),
                      icon: Icons.chat_bubble_outline_rounded,
                      color: SC.green,
                      onTap: () => _openChat(incident),
                    ),
                    const SizedBox(height: 10),
                    _ActionBar(
                      title: l10n.t('sos_crisis_room'),
                      subtitle: l10n.t('sos_open_crisis_room'),
                      icon: Icons.admin_panel_settings_outlined,
                      color: SC.red,
                      filled: true,
                      onTap: () => _openCrisisRoom(incident),
                    ),
                    const SizedBox(height: 16),

                    SosCard(
                      accent: SC.red,
                      onTap: _isCancelling ? null : () => _cancelSos(incident),
                      child: Row(children: [
                        _isCancelling
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: SC.red))
                            : const Icon(Icons.lock_outline_rounded, color: SC.red),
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
                  ]),
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

// ═══ En-tête ═══
class _Header extends StatelessWidget {
  const _Header({required this.publicId, required this.elapsed});
  final String publicId;
  final String elapsed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SosTopBar(
        title: l10n.t('sos_active'),
        subtitle: publicId,
        actions: [Padding(padding: const EdgeInsets.only(right: 8), child: SosPill(l10n.t('sos_status_active'), color: SC.red, filled: true, icon: Icons.fiber_manual_record))],
      ),
      Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: SC.line))),
        child: Row(children: [
          Expanded(child: _HeaderStat(icon: Icons.timer_outlined, label: l10n.t('sos_duration'), value: elapsed, color: SC.red)),
          Container(width: 1, height: 36, color: SC.line),
          const SizedBox(width: 16),
          Expanded(child: _HeaderStat(icon: Icons.tag_rounded, label: l10n.t('sos_identifier'), value: publicId.replaceAll('SOS ', ''), color: SC.green)),
        ]),
      ),
    ]);
  }
}

class _HeaderStat extends StatelessWidget {
  const _HeaderStat({required this.icon, required this.label, required this.value, required this.color});
  final IconData icon;
  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(kSRs)),
        child: Icon(icon, color: color, size: 19),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: sosT(10.5, w: FontWeight.w600, c: SC.muted)),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: sosT(16, w: FontWeight.w900, c: SC.text)),
        ]),
      ),
    ]);
  }
}

// ═══ Contact en cours d'appel ═══
class _ContactCallTile extends StatelessWidget {
  const _ContactCallTile({required this.contact});
  final SosContact contact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final safeName = contact.name.isNotEmpty ? contact.name : l10n.t('sos_unknown');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        label: '${l10n.t('sos_rescuer')} $safeName, ${l10n.t('sos_calling')}',
        child: SosCard(
          accent: SC.green,
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            SosAvatar(url: contact.photoUrl, name: safeName, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(safeName, maxLines: 1, overflow: TextOverflow.ellipsis, style: sosT(14, w: FontWeight.w800)),
                const SizedBox(height: 2),
                Row(children: [
                  Container(width: 7, height: 7, color: SC.green),
                  const SizedBox(width: 6),
                  Text(l10n.t('sos_calling'), style: sosT(12, w: FontWeight.w700, c: SC.green)),
                ]),
              ]),
            ),
            const Icon(Icons.phone_in_talk_rounded, color: SC.green, size: 21),
          ]),
        ),
      ),
    );
  }
}

// ═══ Localisation ═══
class _LocationCard extends StatelessWidget {
  const _LocationCard({required this.incident});
  final SosIncident incident;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasPos = incident.hasLocation && incident.lastLat != null && incident.lastLng != null;
    return Container(
      height: 150,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: SC.greenSoft, borderRadius: BorderRadius.circular(kSR), border: Border.all(color: SC.line)),
      child: Stack(children: [
        const Positioned.fill(child: CustomPaint(painter: SosGridPainter())),
        Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(kSRs), border: Border.all(color: hasPos ? SC.green : SC.line, width: 1.5)),
              child: Icon(Icons.my_location_rounded, color: hasPos ? SC.green : SC.faint, size: 24),
            ),
            const SizedBox(height: 8),
            Text(hasPos ? l10n.t('sos_position_active') : l10n.t('sos_position_waiting'), style: sosT(11.5, w: FontWeight.w700, c: SC.muted)),
          ]),
        ),
        if (hasPos)
          Positioned(
            left: 10,
            top: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(kSRs), border: Border.all(color: SC.line)),
              child: Text('${incident.lastLat!.toStringAsFixed(5)}, ${incident.lastLng!.toStringAsFixed(5)}', style: sosT(11.5, w: FontWeight.w800)),
            ),
          ),
      ]),
    );
  }
}

// ═══ Barre d'action ═══
class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.title, required this.subtitle, required this.icon, required this.color, required this.onTap, this.filled = false});
  final String title, subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final fg = filled ? Colors.white : SC.text;
    return Semantics(
      button: true,
      label: title,
      child: Material(
        color: filled ? color : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kSR), side: BorderSide(color: filled ? color : SC.line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            HapticFeedback.mediumImpact();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: filled ? Colors.white.withValues(alpha: 0.18) : color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(kSRs)),
                child: Icon(icon, color: filled ? Colors.white : color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: sosT(13.5, w: FontWeight.w800, c: fg)),
                  Text(subtitle, style: sosT(11, w: FontWeight.w500, c: filled ? Colors.white.withValues(alpha: 0.85) : SC.muted)),
                ]),
              ),
              Icon(Icons.chevron_right_rounded, color: filled ? Colors.white70 : SC.faint),
            ]),
          ),
        ),
      ),
    );
  }
}

class _EmptyContacts extends StatelessWidget {
  const _EmptyContacts({required this.l10n});
  final AppLocalizations l10n;
  @override
  Widget build(BuildContext context) => SosEmpty(l10n.t('sos_no_rescuers_circle'), icon: Icons.person_add_alt_1_rounded);
}

// ═══ Dialogue PIN ═══
class _PinDialog extends StatefulWidget {
  const _PinDialog();
  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final _ctrl = TextEditingController();
  bool _isInvalid = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final pin = _ctrl.text.trim();
    if (!_isValidPin(pin)) {
      setState(() => _isInvalid = true);
      HapticFeedback.lightImpact();
      return;
    }
    HapticFeedback.mediumImpact();
    Navigator.pop(context, pin);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kSR), side: const BorderSide(color: SC.line)),
      title: Row(children: [
        Container(width: 4, height: 20, color: SC.red),
        const SizedBox(width: 10),
        Expanded(child: Text(l10n.t('sos_pin_title'), style: sosT(16, w: FontWeight.w800))),
      ]),
      content: Semantics(
        textField: true,
        label: l10n.t('sos_pin_label'),
        child: TextField(
          controller: _ctrl,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: _kPinLength,
          autofocus: true,
          onChanged: (_) => setState(() => _isInvalid = false),
          onSubmitted: (_) => _submit(),
          textAlign: TextAlign.center,
          style: sosT(22, w: FontWeight.w800, ls: 8),
          decoration: sosInput('••••', error: _isInvalid ? l10n.t('sos_pin_invalid') : null),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        SosBtn(label: l10n.t('common_cancel'), kind: SosBtnKind.outline, expand: false, height: 44, onPressed: () => Navigator.pop(context)),
        SosBtn(label: l10n.t('common_confirm'), kind: SosBtnKind.danger, expand: false, height: 44, onPressed: _submit),
      ],
    );
  }
}
