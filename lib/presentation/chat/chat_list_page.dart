// lib/presentation/chat/chat_list_page.dart
//
// ChatListPage v8.0 « ORBIT GLASS »
// Blanc + verre dépoli, texte noir/gris, accents de couleur.
// Épinglées en cartes, conversations en blocs, dock flottant.

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:thix_id/features/auth/presentation/providers/auth_controller.dart';
import 'package:thix_id/models/chat/chat_conversation.dart';
import 'package:thix_id/models/chat/chat_message.dart';
import 'package:thix_id/presentation/chat/call/call_history_page.dart';
import 'package:thix_id/presentation/chat/connections_page.dart';
import 'package:thix_id/presentation/chat/providers/chat_list_provider.dart';
import 'package:thix_id/presentation/chat/providers/chat_notification_counters_provider.dart';
import 'package:thix_id/presentation/chat/providers/presence_provider.dart';
import 'package:thix_id/presentation/chat/providers/status_provider.dart';
import 'package:thix_id/presentation/chat/screens/group_create_page.dart';
import 'package:thix_id/presentation/chat/settings/chat_settings_page.dart';
import 'package:thix_id/presentation/chat/widgets/status_story_row.dart';
import 'package:thix_id/services/biometric_service.dart';
import 'package:thix_id/services/chat/connection_service.dart';

import 'chat_screen.dart';
import 'new_conversation_page.dart';
import 'widgets/chat_list_widgets.dart';

// ════════════════════════════════════════════════════════════════════════════
// TOKENS
// ════════════════════════════════════════════════════════════════════════════
class Ct {
  Ct._();
  static const Color ink = Color(0xFF111111);
  static const Color slate = Color(0xFF6B6B70);
  static const Color slateLt = Color(0xFFA1A1AA);
  static const Color mist = Color(0xFFE8E8EA);
  static const Color danger = Color(0xFFE5484D);
  static const Color success = Color(0xFF16A34A);
  static const Color online = Color(0xFF16A34A);
  static const Color warning = Color(0xFFF59E0B);
  static const Color star = Color(0xFFF59E0B);
  static const Color violet = Color(0xFF7C3AED);
  static const Color blue = Color(0xFF2563EB);
  static const Color orange = Color(0xFFEA580C);
  static const Color rose = Color(0xFFE11D48);
  static const List<Color> accents = [violet, blue, orange, rose, success];

  static const double rSm = 10, rMd = 14, rLg = 16, rXl = 20, rPill = 28;
  static const double s1 = 4, s2 = 8, s3 = 12, s4 = 16, s5 = 24, s6 = 32;
  static const double hitMin = 36;

  static List<BoxShadow> shadow(Color base, {double a = 0.05, double blur = 12, double y = 3}) =>
      [BoxShadow(color: base.withValues(alpha: a), blurRadius: blur, offset: Offset(0, y))];

  static bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color surface(BuildContext c) => isDark(c) ? const Color(0xFF000000) : Colors.white;
  static Color card(BuildContext c) => surface(c);
  static Color soft(BuildContext c) => isDark(c) ? const Color(0xFF1C1C1E) : const Color(0xFFF4F4F5);
  static Color textMain(BuildContext c) => isDark(c) ? Colors.white : ink;
  static Color textSecondary(BuildContext c) => isDark(c) ? slateLt : slate;
  static Color border(BuildContext c) => isDark(c) ? const Color(0xFF2C2C2E) : mist;
  static Color searchBg(BuildContext c) => soft(c);
  static Color onInk(BuildContext c) => isDark(c) ? Colors.black : Colors.white;
  static Color accentFor(String id) => accents[id.hashCode.abs() % accents.length];
}

final _connRequestsProvider = StateProvider<List<ConnectionRequest>>((ref) => []);
final _connRequestsLoadingProvider = StateProvider<bool>((ref) => false);

const int _kLoadMoreThresholdPx = 300;
const int _kLoadMoreThrottleMs = 500;
const int _kSearchDebounceMs = 300;
const int _kMaxChatNameLength = 80;
const int _kMaxPreviewLength = 140;
const int _kMaxPinned = 3;
const String _kCallsSeenKey = 'thix_chat_calls_seen_at_v1';
const String _kDraftPrefix = 'thix_chat_draft_v1_';

String _s(BuildContext ctx, String key, {List<String>? args, String? fb}) => clS(ctx, key, args: args, fb: fb);

// ════════════════════════════════════════════════════════════════════════════
// VERRE DÉPOLI
// ════════════════════════════════════════════════════════════════════════════
class CtGlass extends StatelessWidget {
  final Widget child;
  final double radius;
  final double alpha;
  final double blur;
  final EdgeInsetsGeometry? padding;
  const CtGlass({super.key, required this.child, this.radius = Ct.rLg, this.alpha = 0.82, this.blur = 22, this.padding});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Ct.surface(context).withValues(alpha: alpha),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Ct.border(context)),
          ),
          child: Material(type: MaterialType.transparency, child: child),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// PAGE
// ════════════════════════════════════════════════════════════════════════════
class ChatListPage extends ConsumerStatefulWidget {
  const ChatListPage({super.key});
  @override
  ConsumerState<ChatListPage> createState() => _ChatListPageState();
}

class _ChatListPageState extends ConsumerState<ChatListPage> with WidgetsBindingObserver {
  final _searchCtrl = TextEditingController();
  final _scroll = ScrollController();
  final Map<String, String> _drafts = <String, String>{};
  int _selectedNav = 1;
  bool _onlyEscalations = false;
  DateTime? _lastLoadMore;
  Timer? _searchDebounce;
  DateTime _callsSeenAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scroll.addListener(_onScroll);
    unawaited(_loadDrafts());
    unawaited(_loadCallsSeen());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_loadConnectionRequests());
      ref.read(notificationCountersProvider.notifier).refresh(immediate: true);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scroll.removeListener(_onScroll);
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshAll();
      ref.read(notificationCountersProvider.notifier).refresh(immediate: true);
    }
  }

  // ─── Données ───
  Future<void> _loadConnectionRequests() async {
    if (!mounted) return;
    try {
      ref.read(_connRequestsLoadingProvider.notifier).state = true;
      await ref.read(connectionsProvider.notifier).loadInitial();
      if (!mounted) return;
      ref.read(_connRequestsProvider.notifier).state = ref.read(connectionsProvider).received;
    } catch (e) {
      debugPrint('[ChatList] connRequests: $e');
    } finally {
      if (mounted) ref.read(_connRequestsLoadingProvider.notifier).state = false;
    }
  }

  Future<void> _respondToRequest(ConnectionRequest req, bool accept) async {
    final name = ChatListValidators.sanitize(req.sender?.displayName ?? '', maxLength: 30);
    HapticFeedback.mediumImpact();
    ref.read(_connRequestsProvider.notifier).state = ref.read(_connRequestsProvider).where((r) => r.id != req.id).toList();
    try {
      final notifier = ref.read(connectionsProvider.notifier);
      final ok = accept ? await notifier.accept(req.id) : await notifier.reject(req.id);
      if (!mounted) return;
      if (!ok) {
        _showError(_s(context, 'chatlist_request_error', fb: 'Action impossible'));
        unawaited(_loadConnectionRequests());
      } else if (accept) {
        _showSuccess(_s(context, 'chatlist_request_accepted', fb: 'Vous êtes maintenant connecté(e) avec $name'));
      } else {
        _showInfo(_s(context, 'chatlist_request_declined', fb: 'Demande de $name refusée'));
      }
      unawaited(ref.read(notificationCountersProvider.notifier).refresh());
    } catch (e) {
      debugPrint('[ChatList] respondToRequest: $e');
      if (!mounted) return;
      _showError(_errMsg(e));
      unawaited(_loadConnectionRequests());
    }
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - _kLoadMoreThresholdPx) {
      final now = DateTime.now();
      if (_lastLoadMore != null && now.difference(_lastLoadMore!).inMilliseconds < _kLoadMoreThrottleMs) return;
      _lastLoadMore = now;
      ref.read(chatListProvider.notifier).loadMore();
    }
  }

  void _refreshAll() {
    unawaited(ref.read(notificationCountersProvider.notifier).refresh().catchError((e) => debugPrint('[ChatList] Counters: $e')));
    unawaited(ref.read(chatListProvider.notifier).refresh(silent: true).catchError((e) => debugPrint('[ChatList] List: $e')));
    unawaited(ref.read(statusProvider.notifier).refresh().catchError((_) {}));
    unawaited(_loadDrafts());
    unawaited(_loadConnectionRequests());
  }

  void _scrollTop() {
    HapticFeedback.selectionClick();
    if (_scroll.hasClients) _scroll.animateTo(0, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
  }

  Future<void> _loadCallsSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ms = prefs.getInt(_kCallsSeenKey);
      if (ms != null && mounted) setState(() => _callsSeenAt = DateTime.fromMillisecondsSinceEpoch(ms));
    } catch (e) {
      debugPrint('[ChatList] loadCallsSeen: $e');
    }
  }

  Future<void> _markCallsSeen() async {
    final now = DateTime.now();
    if (mounted) setState(() => _callsSeenAt = now);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kCallsSeenKey, now.millisecondsSinceEpoch);
    } catch (e) {
      debugPrint('[ChatList] markCallsSeen: $e');
    }
  }

  int _derivedMissedCalls(List<ChatConversation> all, String me) {
    if (me.isEmpty) return 0;
    var n = 0;
    for (final c in all) {
      final m = c.lastMessage;
      if (m == null || m.senderId == me) continue;
      final type = '${m.mediaType ?? ''}';
      if (type != 'call_audio' && type != 'call_video') continue;
      if (ChatListValidators.isMissedCallText(m.content) && m.createdAt.isAfter(_callsSeenAt)) n++;
    }
    return n;
  }

  Future<void> _loadDrafts() async {
    final uid = ref.read(authControllerProvider).value?.id ?? '';
    if (uid.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final prefix = '$_kDraftPrefix${uid}_';
      final map = <String, String>{};
      for (final k in prefs.getKeys()) {
        if (!k.startsWith(prefix)) continue;
        final v = prefs.getString(k);
        if (v != null && v.trim().isNotEmpty) map[k.substring(prefix.length)] = v;
      }
      if (!mounted) return;
      setState(() {
        _drafts
          ..clear()
          ..addAll(map);
      });
    } catch (e) {
      debugPrint('[ChatList] loadDrafts: $e');
    }
  }

  String _errMsg(Object e) {
    final m = e.toString().toLowerCase();
    if (m.contains('timeout')) return _s(context, 'chatlist_err_timeout');
    if (m.contains('network') || m.contains('socket')) return _s(context, 'chatlist_err_network');
    if (m.contains('permission') || m.contains('policy')) return _s(context, 'chatlist_err_denied');
    return _s(context, 'chatlist_err_generic');
  }

  Future<bool> _guard(FutureOr<void> Function() fn) async {
    try {
      await fn();
      return true;
    } catch (e) {
      debugPrint('[ChatList] action error: $e');
      if (mounted) _showError(_errMsg(e));
      return false;
    }
  }

  // ─── Verrou et ouverture ───
  Future<bool> _promptUnlock(ChatConversation conv) async {
    var bio = false;
    try {
      bio = await BiometricService.instance.isAvailable();
    } catch (_) {}
    if (!mounted) return false;
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UnlockDialog(name: ChatListValidators.sanitize(conv.displayName, maxLength: 40), bioAvailable: bio),
    );
    return ok == true;
  }

  Future<void> _openConversation(ChatConversation conv) async {
    HapticFeedback.mediumImpact();
    if (conv.isLocked) {
      final unlocked = await _promptUnlock(conv);
      if (!mounted) return;
      if (!unlocked) {
        _showInfo(_s(context, 'chatlist_locked_denied'));
        return;
      }
    }
    if (!mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(conversationId: conv.id, conversation: conv)));
    if (!mounted) return;
    _refreshAll();
    unawaited(Future.delayed(const Duration(milliseconds: 350), () {
      if (mounted) _loadDrafts();
    }));
  }

  void _tapConversation(ChatConversation conv) {
    if (ref.read(chatListProvider).isSelectionMode) {
      ref.read(chatListProvider.notifier).toggleSelection(conv.id);
    } else {
      _openConversation(conv);
    }
  }

  void _selectConversation(ChatConversation conv) {
    HapticFeedback.mediumImpact();
    final n = ref.read(chatListProvider.notifier);
    if (!ref.read(chatListProvider).isSelectionMode) n.enterSelectionMode();
    n.toggleSelection(conv.id);
  }

  Future<void> _openNotebook() async {
    HapticFeedback.selectionClick();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      final saved = await showModalBottomSheet<bool>(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (_) => NotebookSheet(prefs: prefs),
      );
      if (saved == true && mounted) _showSuccess(_s(context, 'chatlist_notebook_saved'));
    } catch (e) {
      if (mounted) _showError(_errMsg(e));
    }
  }

  void _navigateTo(int idx) {
    HapticFeedback.lightImpact();
    void back(_) {
      if (mounted) _refreshAll();
    }

    switch (idx) {
      case 0:
        context.pushNamed('connections').then(back);
        break;
      case 1:
        setState(() => _selectedNav = 1);
        _scrollTop();
        break;
      case 2:
        ref.read(notificationCountersProvider.notifier).clearMissedCalls();
        unawaited(_markCallsSeen());
        Navigator.push(context, MaterialPageRoute(builder: (_) => const CallHistoryPage())).then(back);
        break;
      case 3:
        Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatSettingsPage())).then(back);
        break;
    }
  }

  Future<void> _markAllAsRead() async {
    final convs = ref.read(chatListProvider).all.where((c) => c.unreadCount > 0).take(30).toList();
    if (convs.isEmpty) {
      _showInfo(_s(context, 'chatlist_nothing_unread'));
      return;
    }
    final ok = await _guard(() async {
      for (final c in convs) {
        await ref.read(chatListProvider.notifier).markAsRead(c.id);
      }
    });
    if (ok && mounted) _showSuccess(_s(context, 'chatlist_all_read'));
  }

  // ─── Messages courts ───
  void _snack(String message, Color bg, {SnackBarAction? action, int seconds = 2}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor: bg,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Ct.rPill)),
        duration: Duration(seconds: seconds),
        action: action,
      ));
  }

  void _showSuccess(String m) => _snack(m, Ct.success);
  void _showError(String m) {
    HapticFeedback.lightImpact();
    _snack(m, Ct.danger, seconds: 3);
  }

  void _showInfo(String m) => _snack(m, Ct.ink, seconds: 1);
  void _showUndo(String message, VoidCallback onUndo) => _snack(
        message,
        Ct.ink,
        seconds: 4,
        action: SnackBarAction(label: _s(context, 'chatlist_undo'), textColor: Colors.white, onPressed: onUndo),
      );

  // ─── Feuilles flottantes ───
  Future<void> _sheet(Widget Function(BuildContext) body) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: CtGlass(
            radius: 32,
            alpha: 0.95,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.75),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 36, height: 4, decoration: BoxDecoration(color: Ct.border(ctx), borderRadius: BorderRadius.circular(4))),
                  const SizedBox(height: 14),
                  body(ctx),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext ctx, IconData icon, Color color, String title, VoidCallback onTap, {String? subtitle}) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(16)),
        child: Icon(icon, color: color, size: 21),
      ),
      title: Text(title, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: Ct.textMain(ctx))),
      subtitle: subtitle == null ? null : Text(subtitle, style: TextStyle(fontSize: 12, color: Ct.textSecondary(ctx))),
      onTap: onTap,
    );
  }

  void _openNotifications(int pending, int missed, int newConnections) {
    HapticFeedback.selectionClick();
    final unread = ref.read(chatListProvider).totalUnread;
    _sheet((ctx) => Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_s(ctx, 'chatlist_notifications'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Ct.textMain(ctx))),
          const SizedBox(height: 8),
          if (newConnections > 0)
            _row(ctx, Icons.person_add_alt_1_rounded, Ct.blue, _s(ctx, 'chatlist_new_connections', args: ['$newConnections']), () {
              Navigator.pop(ctx);
              _navigateTo(0);
            }),
          if (pending > 0)
            _row(ctx, Icons.swap_vert_rounded, Ct.danger, _s(ctx, 'chatlist_pending_escalations'), () {
              Navigator.pop(ctx);
              context.pushNamed('chatEscalationReceived');
            }, subtitle: _s(ctx, 'chatlist_requires_action')),
          if (missed > 0)
            _row(ctx, Icons.call_missed_rounded, Ct.orange, _s(ctx, 'chatlist_missed_calls', args: ['$missed']), () {
              Navigator.pop(ctx);
              _navigateTo(2);
            }, subtitle: _s(ctx, 'chatlist_tap_to_view')),
          if (unread > 0)
            _row(ctx, Icons.done_all_rounded, Ct.success, _s(ctx, 'chatlist_mark_all_read'), () {
              Navigator.pop(ctx);
              _markAllAsRead();
            }, subtitle: '$unread ${_s(ctx, 'chatlist_unread_label')}'),
          if (pending == 0 && unread == 0 && missed == 0 && newConnections == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Text(_s(ctx, 'chatlist_no_recent'), style: TextStyle(color: Ct.textSecondary(ctx))),
            ),
        ]));
  }

  Widget _bigChoice(BuildContext ctx, IconData icon, Color color, String title, Widget page) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          Navigator.pop(ctx);
          Navigator.push(context, MaterialPageRoute(builder: (_) => page)).then((_) {
            if (mounted) _refreshAll();
          });
        },
        child: Container(
          height: 118,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(24)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            CircleAvatar(radius: 20, backgroundColor: color, child: Icon(icon, color: Colors.white, size: 20)),
            Text(title, maxLines: 2, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Ct.textMain(ctx))),
          ]),
        ),
      ),
    );
  }

  void _showCreateMenu() {
    HapticFeedback.mediumImpact();
    _sheet((ctx) => Row(children: [
          _bigChoice(ctx, Icons.chat_bubble_rounded, Ct.violet, _s(ctx, 'chatlist_new_discussion'), const NewConversationPage()),
          const SizedBox(width: 10),
          _bigChoice(ctx, Icons.group_add_rounded, Ct.blue, _s(ctx, 'chatlist_create_group'), const GroupCreatePage()),
        ]));
  }

  Widget _quickAction(BuildContext ctx, IconData icon, Color color, String label, VoidCallback onTap, {bool enabled = true}) {
    return Expanded(
      child: Opacity(
        opacity: enabled ? 1 : 0.4,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled
              ? () {
                  Navigator.pop(ctx);
                  onTap();
                }
              : null,
          child: Column(children: [
            CircleAvatar(radius: 25, backgroundColor: color.withValues(alpha: 0.12), child: Icon(icon, color: color, size: 22)),
            const SizedBox(height: 6),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Ct.textMain(ctx))),
          ]),
        ),
      ),
    );
  }

  void _showContextMenu(ChatConversation conv) {
    HapticFeedback.mediumImpact();
    final notifier = ref.read(chatListProvider.notifier);
    final canPin = conv.isPinned || ref.read(chatListProvider).canPin;
    _sheet((ctx) => Column(mainAxisSize: MainAxisSize.min, children: [
          Text(
            ChatListValidators.sanitize(conv.displayName, maxLength: 40),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Ct.textMain(ctx)),
          ),
          const SizedBox(height: 16),
          Row(children: [
            _quickAction(ctx, conv.isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined, Ct.violet,
                conv.isPinned ? _s(ctx, 'chatlist_unpin') : _s(ctx, 'chatlist_pin'), () => _guard(() => notifier.togglePin(conv.id)), enabled: canPin),
            _quickAction(ctx, conv.isArchived ? Icons.unarchive_rounded : Icons.archive_outlined, Ct.blue,
                conv.isArchived ? _s(ctx, 'chatlist_unarchive') : _s(ctx, 'chatlist_archive'), () => _guard(() => notifier.toggleArchive(conv.id))),
            _quickAction(ctx, conv.isCurrentlyMuted ? Icons.volume_up_rounded : Icons.volume_off_rounded, Ct.orange,
                conv.isCurrentlyMuted ? _s(ctx, 'chatlist_unmute') : _s(ctx, 'chatlist_mute'), () {
              if (conv.isCurrentlyMuted) {
                _guard(() => notifier.toggleMute(conv.id));
              } else {
                _showMutePicker(conv.id);
              }
            }),
            _quickAction(ctx, conv.isLocked ? Icons.lock_open_rounded : Icons.lock_outline_rounded, Ct.rose,
                conv.isLocked ? _s(ctx, 'chatlist_unlock') : _s(ctx, 'chatlist_lock'), () => _toggleLock(conv)),
          ]),
          const SizedBox(height: 10),
          if (conv.unreadCount == 0)
            _row(ctx, Icons.mark_unread_chat_alt_rounded, Ct.success, _s(ctx, 'chatlist_mark_unread'), () {
              Navigator.pop(ctx);
              _guard(() => notifier.markAsUnread(conv.id));
            }),
          _row(ctx, Icons.delete_outline_rounded, Ct.danger, _s(ctx, 'chatlist_delete'), () {
            Navigator.pop(ctx);
            _confirmAndDeleteSingle(conv);
          }, subtitle: _s(ctx, 'chatlist_delete_subtitle')),
        ]));
  }

  Future<bool> _confirm(String title, String message, String action) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Ct.card(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Ct.rPill)),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w900, color: Ct.textMain(ctx))),
        content: Text(message, style: TextStyle(color: Ct.textSecondary(ctx))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(_s(ctx, 'common_cancel'), style: TextStyle(color: Ct.textSecondary(ctx)))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Ct.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _toggleLock(ChatConversation conv) async {
    final notifier = ref.read(chatListProvider.notifier);
    if (conv.isLocked) {
      final ok = await _promptUnlock(conv);
      if (!mounted) return;
      if (!ok) {
        _showInfo(_s(context, 'chatlist_locked_denied'));
        return;
      }
      await _guard(() => notifier.toggleLock(conv.id));
      return;
    }
    if (!await ChatLockVault.hasPassword()) {
      if (!mounted) return;
      final defined = await showDialog<bool>(context: context, builder: (_) => const DefinePasswordDialog());
      if (defined != true) return;
    }
    if (!mounted) return;
    final ok = await _confirm(_s(context, 'chatlist_lock_confirm_title'), _s(context, 'chatlist_lock_confirm_message_pwd'), _s(context, 'chatlist_lock'));
    if (!ok || !mounted) return;
    await _guard(() => notifier.toggleLock(conv.id));
  }

  void _showMutePicker(String convId) {
    Widget option(BuildContext ctx, String label, Duration? duration) => _row(ctx, Icons.timer_outlined, Ct.orange, label, () async {
          Navigator.pop(ctx);
          final ok = await _guard(() => ref.read(chatListProvider.notifier).toggleMute(convId, duration: duration));
          if (ok && mounted) _showSuccess(_s(context, 'chatlist_muted_success'));
        });
    _sheet((ctx) => Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_s(ctx, 'chatlist_mute_title'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Ct.textMain(ctx))),
          const SizedBox(height: 8),
          option(ctx, _s(ctx, 'chatlist_mute_8h'), const Duration(hours: 8)),
          option(ctx, _s(ctx, 'chatlist_mute_1w'), const Duration(days: 7)),
          option(ctx, _s(ctx, 'chatlist_mute_forever'), null),
        ]));
  }

  Future<void> _confirmAndDeleteSingle(ChatConversation conv) async {
    final ok = await _confirm(_s(context, 'chatlist_delete_title'), _s(context, 'chatlist_delete_message'), _s(context, 'common_delete'));
    if (!ok || !mounted) return;
    final notifier = ref.read(chatListProvider.notifier);
    final done = await _guard(() async {
      notifier.toggleSelection(conv.id);
      await notifier.bulkDelete();
    });
    if (!mounted) return;
    if (done) _showSuccess(_s(context, 'chatlist_deleted'));
    _refreshAll();
  }

  void _openRequestsSheet() {
    _sheet((_) => Consumer(builder: (ctx, r, __) {
          final requests = r.watch(_connRequestsProvider);
          return Column(mainAxisSize: MainAxisSize.min, children: [
            Text(_s(ctx, 'chatlist_connection_requests', fb: 'Demandes de connexion'), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Ct.textMain(ctx))),
            const SizedBox(height: 10),
            if (requests.isEmpty)
              Padding(padding: const EdgeInsets.all(24), child: Text('Aucune demande en attente', style: TextStyle(color: Ct.textSecondary(ctx)))),
            for (final req in requests)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  _avatar(ctx, ChatListValidators.sanitizeUrl(req.sender?.avatarUrl), req.sender?.displayName ?? '', 44),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      ChatListValidators.sanitize(req.sender?.displayName ?? '—', maxLength: 30),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w800, color: Ct.textMain(ctx)),
                    ),
                  ),
                  IconButton.filledTonal(tooltip: 'Refuser', onPressed: () => _respondToRequest(req, false), icon: const Icon(Icons.close_rounded, size: 18)),
                  const SizedBox(width: 4),
                  IconButton.filled(
                    tooltip: 'Accepter',
                    style: IconButton.styleFrom(backgroundColor: Ct.success, foregroundColor: Colors.white),
                    onPressed: () => _respondToRequest(req, true),
                    icon: const Icon(Icons.check_rounded, size: 18),
                  ),
                ]),
              ),
          ]);
        }));
  }

  // ─── Aperçu ───
  ChatListPreview _buildPreview(ChatConversation conv, String me) {
    final ctx = context;
    if (conv.isLocked) return ChatListPreview(_s(ctx, 'chatlist_locked_preview'), icon: Icons.lock_rounded);
    final localDraft = _drafts[conv.id];
    final draftRaw = (localDraft != null && localDraft.trim().isNotEmpty) ? localDraft : conv.draft;
    final draft = ChatListValidators.sanitize(draftRaw, maxLength: 100, singleLine: true);
    if (draft.isNotEmpty) return ChatListPreview(draft, prefix: _s(ctx, 'chatlist_draft_prefix'));
    final m = conv.lastMessage;
    if (m == null) return ChatListPreview(_s(ctx, 'chatlist_new_conversation'));
    if (m.isDeletedForAll || m.isDeleted) return ChatListPreview(_s(ctx, 'chatlist_msg_deleted'), icon: Icons.block, color: Ct.slateLt);
    if (m.isExpired) return ChatListPreview(_s(ctx, 'chatlist_msg_expired'), icon: Icons.timer_outlined, color: Ct.slateLt);
    final type = '${m.mediaType ?? ''}';
    if (type == 'system_screenshot') {
      return ChatListPreview(_s(ctx, 'chatlist_screenshot', fb: 'Capture d’écran effectuée'), icon: Icons.screenshot_rounded, color: Ct.warning);
    }
    if (type == 'call_audio' || type == 'call_video') {
      final video = type == 'call_video';
      if (ChatListValidators.isMissedCallText(m.content)) {
        return ChatListPreview(_s(ctx, video ? 'chatlist_call_missed_video' : 'chatlist_call_missed'), icon: Icons.call_missed_rounded, color: Ct.danger, strong: conv.unreadCount > 0);
      }
      if (m.senderId == me) return ChatListPreview(_s(ctx, 'chatlist_call_outgoing'), icon: Icons.call_made_rounded, color: Ct.success);
      return ChatListPreview(_s(ctx, 'chatlist_call_incoming'), icon: Icons.call_received_rounded, color: Ct.slate);
    }
    ChatListPreview photo() => ChatListPreview(_s(ctx, 'chatlist_photo'), icon: Icons.photo_camera_rounded);
    ChatListPreview video() => ChatListPreview(_s(ctx, 'chatlist_video'), icon: Icons.videocam_rounded);
    ChatListPreview audio() => ChatListPreview(_s(ctx, 'chatlist_audio_message'), icon: Icons.mic_rounded);
    if (type == 'image') return photo();
    if (type == 'video') return video();
    if (type == 'audio') return audio();
    if (type == 'sticker') return ChatListPreview(_s(ctx, 'chatlist_sticker'), icon: Icons.emoji_emotions_outlined);
    final raw = m.content;
    if (type == 'file') {
      final name = ChatListValidators.sanitize(m.mediaName ?? raw, maxLength: 60, singleLine: true);
      return ChatListPreview(name.isEmpty ? '—' : name, icon: Icons.insert_drive_file_rounded);
    }
    if (raw.isEmpty) return ChatListPreview(_s(ctx, 'chatlist_new_conversation'));
    if (ChatListValidators.isEncrypted(raw)) return ChatListPreview(_s(ctx, 'chatlist_protected_message'), icon: Icons.lock_rounded);
    if (ChatListValidators.isImageFile(raw)) return photo();
    if (ChatListValidators.isVideoFile(raw)) return video();
    if (ChatListValidators.isAudioFile(raw)) return audio();
    if (raw.contains('PRODUCT_REF')) return ChatListPreview(_s(ctx, 'chatlist_product', fb: 'Produit partagé'), icon: Icons.shopping_bag_outlined);
    return ChatListPreview(ChatListValidators.sanitize(raw, maxLength: _kMaxPreviewLength, singleLine: true));
  }

  String _fmt(DateTime d) {
    final local = d.toLocal();
    final now = DateTime.now();
    final day = DateTime(local.year, local.month, local.day);
    final today = DateTime(now.year, now.month, now.day);
    if (day == today) return DateFormat('HH:mm').format(local);
    if (day == today.subtract(const Duration(days: 1))) return _s(context, 'chatlist_yesterday');
    if (now.difference(local).inDays < 7) {
      try {
        return DateFormat('EEEE', Localizations.localeOf(context).languageCode).format(local);
      } catch (_) {
        return DateFormat('EEEE', 'fr_FR').format(local);
      }
    }
    return DateFormat('dd/MM/yy').format(local);
  }

  String _chatName(ChatConversation conv, String me, String myName) {
    var name = ChatListValidators.sanitize(conv.displayName, maxLength: _kMaxChatNameLength);
    if (conv.isGroup) return name.isEmpty ? _s(context, 'chatlist_group_thix') : name;
    if (name.isEmpty || name.trim() == myName.trim()) {
      final other = conv.participantIds.firstWhere((id) => id != me, orElse: () => '');
      final shortId = other.length > 4 ? other.substring(0, 4) : other;
      name = '${_s(context, 'chatlist_contact_thix')} (ID: $shortId)';
    }
    return name;
  }

  // ─── Avatar carré arrondi ───
  Widget _avatar(BuildContext ctx, String? url, String name, double size, {bool group = false}) {
    final color = Ct.accentFor(name);
    final fallback = Container(
      color: color.withValues(alpha: 0.14),
      alignment: Alignment.center,
      child: group
          ? Icon(Icons.group_rounded, color: color, size: size * 0.46)
          : Text(ChatListValidators.safeInitial(name), style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: size * 0.36)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.36),
      child: SizedBox(
        width: size,
        height: size,
        child: url != null
            ? CachedNetworkImage(imageUrl: url, fit: BoxFit.cover, memCacheWidth: 160, placeholder: (_, __) => fallback, errorWidget: (_, __, ___) => fallback)
            : fallback,
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════════
  // BUILD
  // ════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(chatListProvider);
    final counters = ref.watch(notificationCountersProvider);

    ref.listen<NotificationCounters>(notificationCountersProvider, (previous, next) {
      if (!mounted) return;
      if (next.newConnections > (previous?.newConnections ?? 0)) {
        HapticFeedback.mediumImpact();
        unawaited(_loadConnectionRequests());
        _snack(
          _s(context, 'chatlist_new_connections', args: ['${next.newConnections}']),
          Ct.ink,
          seconds: 4,
          action: SnackBarAction(label: _s(context, 'chatlist_network'), textColor: Colors.white, onPressed: () => _navigateTo(0)),
        );
      }
    });

    final user = ref.watch(authControllerProvider).value;
    final me = user?.id ?? '';
    final myName = ChatListValidators.sanitize(user?.displayName ?? '', maxLength: _kMaxChatNameLength);
    final myPhoto = ChatListValidators.sanitizeUrl(user?.photoUrl);
    final onlineIds = ref.watch(presenceProvider).onlineUserIds;
    final requests = ref.watch(_connRequestsProvider);
    final missed = math.max(counters.missedCalls, _derivedMissedCalls(state.all, me));

    final online = <ChatConversation>[];
    final seen = <String>{};
    for (final c in state.filtered) {
      if (c.isGroup || c.isLocked) continue;
      final other = c.participantIds.firstWhere((id) => id != me, orElse: () => '');
      if (other.isNotEmpty && onlineIds.contains(other) && seen.add(other)) online.add(c);
    }

    final searching = _searchCtrl.text.trim().isNotEmpty;
    final inArchive = state.filterIndex == ChatFilter.archived;
    var list = state.filtered.toList();
    if (_onlyEscalations) list = list.where((c) => c.isEscalation).toList();
    final showPinned = state.filterIndex == ChatFilter.all && !searching && !_onlyEscalations;
    final pinned = showPinned ? list.where((c) => c.isPinned).take(_kMaxPinned).toList() : <ChatConversation>[];
    if (pinned.isNotEmpty) {
      final pinnedIds = pinned.map((c) => c.id).toSet();
      list = list.where((c) => !pinnedIds.contains(c.id)).toList();
    }
    final topPad = MediaQuery.of(context).padding.top + 118;
    final safeBottom = MediaQuery.of(context).padding.bottom;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (state.isSelectionMode) {
          ref.read(chatListProvider.notifier).exitSelectionMode();
        } else {
          context.go('/');
        }
      },
      child: Scaffold(
        backgroundColor: Ct.surface(context),
        body: Stack(children: [
          if (state.isLoading)
            Center(child: CircularProgressIndicator(color: Ct.textMain(context), strokeWidth: 2.5))
          else
            RefreshIndicator(
              color: Ct.textMain(context),
              backgroundColor: Ct.surface(context),
              edgeOffset: topPad,
              onRefresh: () async {
                HapticFeedback.selectionClick();
                _refreshAll();
              },
              child: CustomScrollView(
                controller: _scroll,
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                slivers: [
                  SliverToBoxAdapter(child: SizedBox(height: topPad)),
                  SliverToBoxAdapter(child: _buildSearch()),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: StatusStoryRow(currentUserId: me, currentUserAvatar: myPhoto, currentUserName: myName),
                    ),
                  ),
                  if (online.isNotEmpty) SliverToBoxAdapter(child: _buildOnline(online)),
                  if (requests.isNotEmpty) SliverToBoxAdapter(child: _buildRequestsLine(requests)),
                  if (state.pendingEscalations > 0)
                    SliverToBoxAdapter(
                      child: _banner(Icons.swap_vert_rounded, Ct.danger, '${state.pendingEscalations} ${_s(context, 'chatlist_pending_escalations')}',
                          () => context.pushNamed('chatEscalationReceived')),
                    ),
                  if (inArchive)
                    SliverToBoxAdapter(
                      child: _banner(Icons.arrow_back_rounded, Ct.blue, _s(context, 'chatlist_back_to_chats', fb: 'Retour aux discussions'),
                          () => ref.read(chatListProvider.notifier).setFilter(ChatFilter.all)),
                    )
                  else if (showPinned && state.archivedCount > 0)
                    SliverToBoxAdapter(
                      child: _banner(Icons.archive_outlined, Ct.blue, '${_s(context, 'chatlist_archived_row', fb: 'Archivées')} (${state.archivedCount})',
                          () => ref.read(chatListProvider.notifier).setFilter(ChatFilter.archived)),
                    ),
                  if (pinned.isNotEmpty) SliverToBoxAdapter(child: _buildPinned(pinned, me, myName, onlineIds, state.selectedIds)),
                  if (list.isEmpty && pinned.isEmpty)
                    SliverToBoxAdapter(child: _buildEmpty(searching, inArchive))
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (ctx, i) => _buildTile(list[i], me, myName, onlineIds, state.isSelectionMode, state.selectedIds.contains(list[i].id)),
                        childCount: list.length,
                      ),
                    ),
                  if (state.isLoadingMore)
                    SliverToBoxAdapter(
                      child: Padding(padding: const EdgeInsets.all(20), child: Center(child: CircularProgressIndicator(color: Ct.textMain(context), strokeWidth: 2))),
                    ),
                  SliverToBoxAdapter(child: SizedBox(height: 170 + safeBottom)),
                ],
              ),
            ),
          Positioned(top: 0, left: 0, right: 0, child: _buildHeader(state, missed, counters.newConnections)),
          if (state.isSelectionMode)
            Positioned(left: 12, right: 12, bottom: safeBottom + 12, child: _buildBulkBar())
          else ...[
            Positioned(right: 16, bottom: safeBottom + 86, child: _buildFab()),
            Positioned(left: 12, right: 12, bottom: safeBottom + 10, child: _buildDock(counters.newConnections, state.totalUnread, missed)),
          ],
        ]),
      ),
    );
  }

  Widget _roundBtn(IconData icon, Color color, String label, VoidCallback onTap, {bool badge = false}) {
    return IconButton(
      tooltip: label,
      style: IconButton.styleFrom(backgroundColor: color.withValues(alpha: 0.10), fixedSize: const Size(40, 40)),
      onPressed: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      icon: Badge(isLabelVisible: badge, smallSize: 8, backgroundColor: Ct.danger, child: Icon(icon, size: 20, color: color)),
    );
  }

  Widget _buildHeader(dynamic state, int missed, int newConnections) {
    final bool bell = state.pendingEscalations > 0 || state.totalUnread > 0 || missed > 0 || newConnections > 0;
    final labels = <String>[
      _s(context, 'chatlist_filter_all'),
      _s(context, 'chatlist_filter_unread'),
      _s(context, 'chatlist_filter_teams'),
      _s(context, 'chatlist_filter_personal'),
      _s(context, 'chatlist_filter_pinned'),
      _s(context, 'chatlist_filter_archived'),
    ];

    Widget tab(String label, bool selected, Color color, VoidCallback onTap, {int count = 0}) {
      return Padding(
        padding: const EdgeInsets.only(right: 6),
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: selected ? color : Ct.soft(context), borderRadius: BorderRadius.circular(Ct.rPill)),
            child: Text(
              count > 0 ? '$label  $count' : label,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: selected ? (color == Ct.danger ? Colors.white : Ct.onInk(context)) : Ct.textSecondary(context)),
            ),
          ),
        ),
      );
    }

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
          decoration: BoxDecoration(color: Ct.surface(context).withValues(alpha: 0.82), border: Border(bottom: BorderSide(color: Ct.border(context)))),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
              height: 68,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 10, 0),
                child: Row(children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => context.go('/'),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Messages', style: TextStyle(fontSize: 27, height: 1.1, fontWeight: FontWeight.w900, letterSpacing: -0.8, color: Ct.textMain(context))),
                        Text(
                          state.totalUnread > 0 ? '${state.totalUnread} ${_s(context, 'chatlist_unread_label')}' : 'THIX Chat',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Ct.textSecondary(context)),
                        ),
                      ]),
                    ),
                  ),
                  _roundBtn(Icons.swap_vert_rounded, Ct.rose, _s(context, 'chatlist_escalations'), () => context.pushNamed('chatEscalationReceived'), badge: state.pendingEscalations > 0),
                  _roundBtn(Icons.menu_book_outlined, Ct.violet, _s(context, 'chatlist_notebook'), _openNotebook),
                  _roundBtn(Icons.notifications_none_rounded, Ct.orange, _s(context, 'chatlist_notifications'),
                      () => _openNotifications(state.pendingEscalations, missed, newConnections), badge: bell),
                ]),
              ),
            ),
            SizedBox(
              height: 50,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 6, 10, 10),
                children: [
                  for (var i = 0; i < labels.length; i++)
                    tab(labels[i], state.filterIndex == i && !_onlyEscalations, Ct.textMain(context), () {
                      setState(() => _onlyEscalations = false);
                      ref.read(chatListProvider.notifier).setFilter(i);
                    }, count: i == 1 ? state.totalUnread : (i == 5 ? state.archivedCount : 0)),
                  tab(_s(context, 'chatlist_filter_escalations', fb: 'Escalades'), _onlyEscalations, Ct.danger,
                      () => setState(() => _onlyEscalations = !_onlyEscalations)),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: TextField(
        controller: _searchCtrl,
        textInputAction: TextInputAction.search,
        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Ct.textMain(context)),
        onChanged: (v) {
          _searchDebounce?.cancel();
          setState(() {});
          _searchDebounce = Timer(const Duration(milliseconds: _kSearchDebounceMs), () {
            if (!mounted) return;
            ref.read(chatListProvider.notifier).search(ChatListValidators.sanitize(v, maxLength: 100, singleLine: true));
          });
        },
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: Ct.soft(context),
          hintText: _s(context, 'chatlist_search_hint'),
          hintStyle: TextStyle(fontSize: 13, color: Ct.textSecondary(context)),
          prefixIcon: Icon(Icons.search_rounded, size: 19, color: Ct.textSecondary(context)),
          suffixIcon: _searchCtrl.text.isEmpty
              ? null
              : IconButton(
                  tooltip: _s(context, 'common_clear'),
                  icon: Icon(Icons.close_rounded, size: 17, color: Ct.textSecondary(context)),
                  onPressed: () {
                    _searchDebounce?.cancel();
                    _searchCtrl.clear();
                    setState(() {});
                    ref.read(chatListProvider.notifier).search('');
                  },
                ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
        ),
      ),
    );
  }

  Widget _buildOnline(List<ChatConversation> online) {
    return SizedBox(
      height: 54,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
        itemCount: online.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (ctx, i) {
          final conv = online[i];
          final name = ChatListValidators.sanitize(conv.displayName.split(' ').first, maxLength: 20);
          return GestureDetector(
            onTap: () => _openConversation(conv),
            child: Container(
              padding: const EdgeInsets.fromLTRB(5, 5, 12, 5),
              decoration: BoxDecoration(border: Border.all(color: Ct.border(ctx)), borderRadius: BorderRadius.circular(Ct.rPill)),
              child: Row(children: [
                _avatar(ctx, ChatListValidators.sanitizeUrl(conv.displayAvatar), name, 32),
                const SizedBox(width: 8),
                Text(name, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Ct.textMain(ctx))),
                const SizedBox(width: 6),
                Container(width: 7, height: 7, decoration: const BoxDecoration(color: Ct.online, shape: BoxShape.circle)),
              ]),
            ),
          );
        },
      ),
    );
  }

  Widget _banner(IconData icon, Color color, String label, VoidCallback onTap, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Material(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 10),
              Expanded(child: Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Ct.textMain(context)))),
              trailing ?? Icon(Icons.chevron_right_rounded, size: 18, color: color),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _buildRequestsLine(List<ConnectionRequest> requests) {
    return _banner(
      Icons.person_add_alt_1_rounded,
      Ct.success,
      '${_s(context, 'chatlist_connection_requests', fb: 'Demandes de connexion')} (${requests.length})',
      _openRequestsSheet,
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        for (final r in requests.take(3))
          Padding(
            padding: const EdgeInsets.only(left: 3),
            child: _avatar(context, ChatListValidators.sanitizeUrl(r.sender?.avatarUrl), r.sender?.displayName ?? '', 22),
          ),
      ]),
    );
  }

  Widget _buildPinned(List<ChatConversation> pinned, String me, String myName, Set<String> onlineIds, Set<String> selectedIds) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(children: [
        for (var i = 0; i < _kMaxPinned; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: i >= pinned.length
                ? const SizedBox.shrink()
                : Builder(builder: (ctx) {
                    final conv = pinned[i];
                    final name = _chatName(conv, me, myName);
                    final color = Ct.accentFor(conv.id);
                    final selected = selectedIds.contains(conv.id);
                    final preview = _buildPreview(conv, me);
                    final isOnline = !conv.isGroup && conv.participantIds.any((id) => id != me && onlineIds.contains(id));
                    return GestureDetector(
                      onTap: () => _tapConversation(conv),
                      onLongPress: () => _selectConversation(conv),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 132,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.09),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: selected ? Ct.textMain(ctx) : color.withValues(alpha: 0.20), width: selected ? 2 : 1),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Badge(
                              isLabelVisible: isOnline,
                              smallSize: 10,
                              backgroundColor: Ct.online,
                              child: _avatar(ctx, ChatListValidators.sanitizeUrl(conv.displayAvatar), name, 42, group: conv.isGroup),
                            ),
                            const Spacer(),
                            if (conv.unreadCount > 0)
                              _count(conv.unreadCount)
                            else if (conv.isEscalation)
                              const Icon(Icons.swap_vert_rounded, size: 17, color: Ct.danger),
                          ]),
                          const Spacer(),
                          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: Ct.textMain(ctx))),
                          Row(children: [
                            Expanded(child: Text(preview.text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: Ct.textSecondary(ctx)))),
                            if (!ref.read(chatListProvider).isSelectionMode)
                              GestureDetector(onTap: () => _showContextMenu(conv), child: Icon(Icons.more_horiz_rounded, size: 18, color: color)),
                          ]),
                        ]),
                      ),
                    );
                  }),
          ),
        ],
      ]),
    );
  }

  Widget _count(int n) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: Ct.danger, borderRadius: BorderRadius.circular(Ct.rPill)),
      child: Text(n > 99 ? '99+' : '$n', style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w900)),
    );
  }

  Widget _buildTile(ChatConversation conv, String me, String myName, Set<String> onlineIds, bool selectionMode, bool selected) {
    final name = _chatName(conv, me, myName);
    final preview = _buildPreview(conv, me);
    final unread = conv.unreadCount > 0;
    final color = Ct.accentFor(conv.id);
    final isOnline = !conv.isGroup && conv.participantIds.any((id) => id != me && onlineIds.contains(id));
    final secondary = Ct.textSecondary(context);
    final background = selected ? Ct.soft(context) : (unread ? Color.alphaBlend(color.withValues(alpha: 0.07), Ct.surface(context)) : Ct.surface(context));

    Widget swipeBg(Alignment align, IconData icon, Color c) => Container(
          alignment: align,
          padding: const EdgeInsets.symmetric(horizontal: 22),
          decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(24)),
          child: Icon(icon, color: c),
        );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Dismissible(
        key: ValueKey('tile_${conv.id}'),
        direction: selectionMode ? DismissDirection.none : DismissDirection.horizontal,
        background: swipeBg(Alignment.centerLeft, Icons.done_all_rounded, Ct.success),
        secondaryBackground: swipeBg(Alignment.centerRight, Icons.archive_outlined, Ct.warning),
        confirmDismiss: (dir) async {
          HapticFeedback.selectionClick();
          final notifier = ref.read(chatListProvider.notifier);
          if (dir == DismissDirection.endToStart) {
            final wasArchived = conv.isArchived;
            final ok = await _guard(() => notifier.toggleArchive(conv.id));
            if (ok && mounted) {
              _showUndo(
                wasArchived ? _s(context, 'chatlist_unarchived') : _s(context, 'chatlist_archived'),
                () => _guard(() => notifier.toggleArchive(conv.id)),
              );
            }
          } else {
            final ok = await _guard(() => unread ? notifier.markAsRead(conv.id) : notifier.markAsUnread(conv.id));
            if (ok && mounted) _showInfo(_s(context, unread ? 'chatlist_marked_read' : 'chatlist_marked_unread'));
          }
          return false;
        },
        child: Material(
          color: background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: selected ? Ct.textMain(context) : Ct.border(context), width: selected ? 1.6 : 1),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () => _tapConversation(conv),
            onLongPress: () => _selectConversation(conv),
            child: Padding(
              padding: const EdgeInsets.all(11),
              child: Row(children: [
                Badge(
                  isLabelVisible: isOnline || selected,
                  smallSize: 12,
                  backgroundColor: selected ? Ct.textMain(context) : Ct.online,
                  child: _avatar(context, ChatListValidators.sanitizeUrl(conv.displayAvatar), name, 54, group: conv.isGroup),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, fontWeight: unread ? FontWeight.w900 : FontWeight.w700, color: Ct.textMain(context)))),
                      if (conv.isPinned) Icon(Icons.push_pin_rounded, size: 13, color: color),
                      if (conv.isCurrentlyMuted) Icon(Icons.volume_off_rounded, size: 13, color: secondary),
                      if (conv.isLocked) Icon(Icons.lock_rounded, size: 13, color: secondary),
                      const SizedBox(width: 6),
                      Text(_fmt(conv.lastMessage?.createdAt ?? conv.updatedAt), style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: unread ? color : secondary)),
                    ]),
                    const SizedBox(height: 5),
                    Row(children: [
                      if (conv.isEscalation)
                        Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: Ct.danger.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                          child: const Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.swap_vert_rounded, size: 11, color: Ct.danger),
                            SizedBox(width: 2),
                            Text('Escalade', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: Ct.danger)),
                          ]),
                        ),
                      if (preview.icon != null) ...[Icon(preview.icon, size: 14, color: preview.color ?? secondary), const SizedBox(width: 4)],
                      if (preview.prefix != null) Text('${preview.prefix} ', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Ct.orange)),
                      Expanded(
                        child: Text(
                          preview.text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: preview.strong || unread ? FontWeight.w700 : FontWeight.w500,
                            color: preview.color ?? (unread ? Ct.textMain(context) : secondary),
                          ),
                        ),
                      ),
                      if (unread) _count(conv.unreadCount),
                      if (!selectionMode)
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _showContextMenu(conv),
                          child: Padding(padding: const EdgeInsets.only(left: 6), child: Icon(Icons.more_vert_rounded, size: 18, color: secondary)),
                        ),
                    ]),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty(bool searching, bool inArchive) {
    final label = searching
        ? _s(context, 'chatlist_no_results')
        : _onlyEscalations
            ? _s(context, 'chatlist_no_escalation', fb: 'Aucune escalade')
            : inArchive
                ? _s(context, 'chatlist_no_archived')
                : _s(context, 'chatlist_no_conversation');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 64),
      child: Column(children: [
        CircleAvatar(radius: 38, backgroundColor: Ct.violet.withValues(alpha: 0.10), child: Icon(searching ? Icons.search_off_rounded : Icons.forum_outlined, size: 34, color: Ct.violet)),
        const SizedBox(height: 14),
        Text(label, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Ct.textSecondary(context))),
      ]),
    );
  }

  Widget _buildFab() {
    return GestureDetector(
      onTap: _showCreateMenu,
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Ct.violet, Ct.blue]),
          borderRadius: BorderRadius.circular(Ct.rPill),
          boxShadow: Ct.shadow(Ct.violet, a: 0.35, blur: 16, y: 6),
        ),
        child: const Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.edit_rounded, size: 19, color: Colors.white),
          SizedBox(width: 8),
          Text('Nouveau', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
        ]),
      ),
    );
  }

  Widget _buildDock(int network, int unread, int missed) {
    Widget item(int index, IconData icon, String label, Color color, int badge) {
      final active = _selectedNav == index;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _navigateTo(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            margin: const EdgeInsets.all(5),
            decoration: BoxDecoration(color: active ? color.withValues(alpha: 0.12) : Colors.transparent, borderRadius: BorderRadius.circular(24)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Badge(
                isLabelVisible: badge > 0,
                backgroundColor: Ct.danger,
                label: Text(badge > 9 ? '9+' : '$badge'),
                child: Icon(icon, size: 22, color: active ? color : Ct.textSecondary(context)),
              ),
              const SizedBox(height: 2),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: active ? Ct.textMain(context) : Ct.textSecondary(context))),
            ]),
          ),
        ),
      );
    }

    return CtGlass(
      radius: 30,
      child: SizedBox(
        height: 62,
        child: Row(children: [
          item(0, Icons.people_alt_rounded, 'Réseau', Ct.success, network),
          item(1, Icons.forum_rounded, 'Discussions', Ct.violet, unread),
          item(2, Icons.call_rounded, 'Appels', Ct.blue, missed),
          item(3, Icons.settings_rounded, 'Réglages', Ct.orange, 0),
        ]),
      ),
    );
  }

  Widget _buildBulkBar() {
    final state = ref.watch(chatListProvider);
    final notifier = ref.read(chatListProvider.notifier);

    Future<void> run(Future<void> Function() action, String successKey) async {
      final ok = await _guard(action);
      if (ok && mounted) _showSuccess(_s(context, successKey));
    }

    return CtGlass(
      radius: 30,
      alpha: 0.95,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      child: Row(children: [
        Expanded(
          child: Text(_s(context, 'chatlist_selected_count', args: ['${state.selectedIds.length}']), style: TextStyle(fontWeight: FontWeight.w900, color: Ct.textMain(context))),
        ),
        IconButton(
          tooltip: _s(context, 'chatlist_archive'),
          icon: const Icon(Icons.archive_outlined, color: Ct.blue),
          onPressed: () => run(() async => await notifier.bulkArchive(), 'chatlist_bulk_archived'),
        ),
        IconButton(
          tooltip: _s(context, 'chatlist_mark_read'),
          icon: const Icon(Icons.done_all_rounded, color: Ct.success),
          onPressed: () => run(() async => await notifier.bulkMarkAsRead(), 'chatlist_bulk_marked_read'),
        ),
        IconButton(
          tooltip: _s(context, 'chatlist_delete'),
          icon: const Icon(Icons.delete_outline_rounded, color: Ct.danger),
          onPressed: () async {
            final ok = await _confirm(
              _s(context, 'chatlist_delete_title'),
              _s(context, 'chatlist_bulk_delete_confirm', args: ['${state.selectedIds.length}']),
              _s(context, 'common_delete'),
            );
            if (ok && mounted) await run(() async => await notifier.bulkDelete(), 'chatlist_bulk_deleted');
          },
        ),
        IconButton(
          tooltip: _s(context, 'common_cancel'),
          icon: Icon(Icons.close_rounded, color: Ct.textSecondary(context)),
          onPressed: () => notifier.exitSelectionMode(),
        ),
      ]),
    );
  }
}
