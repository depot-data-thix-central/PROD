// lib/presentation/chat/chat_list_page.dart
//
// ChatListPage — v6.0 « FUSION PREMIUM VERTE »
// ✅ Design 100 % aligné sur la homepage THIX HUB (vert NYIKA + noir)
// ✅ Tokens Ct = miroir exact de Ent (gradient #22C55E → #15803D)
// ✅ Header verre dépoli + logo T gradient + THIX• Chat
// ✅ Tuiles & nav bottom reconstruites en vert (FAB central, soulignement vert)
// ✅ Logique v5.4 conservée à 100 % (verrou, brouillons, escalades, archivage…)
//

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
import 'package:thix_id/core/theme/thix_design_policy.dart';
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
// DESIGN TOKENS — MIROIR EXACT DE Ent (homepage THIX HUB, vert NYIKA + noir)
// ════════════════════════════════════════════════════════════════════════════
class Ct {
  Ct._();

  // Base neutre = Ent
  static const Color ink     = Color(0xFF0A0A0B);
  static const Color inkSoft = Color(0xFF1F2023);
  static const Color slate   = Color(0xFF6B7280); // = Ent.zinc
  static const Color slateLt = Color(0xFF9CA3AF); // = Ent.zincLight
  static const Color mist    = Color(0xFFE5E7EB);

  // Accent VERT NYIKA (= Ent.green / greenDeep / greenSoft)
  static const Color accent     = Color(0xFF16A34A);
  static const Color accentDp   = Color(0xFF15803D);
  static const Color accentSoft = Color(0xFF4ADE80);
  static const Color accentPale = Color(0xFFDCFCE7); // = Ent.greenPale

  // Pastels homepage
  static const Color mint  = Color(0xFFE5F6EB);
  static const Color rose  = Color(0xFFFBE9EC);
  static const Color amber = Color(0xFFFDF3E0);
  static const Color lilas = Color(0xFFF3E8FF);

  // Sémantique (= Ent.live pour le rouge)
  static const Color danger  = Color(0xFFE5484D);
  static const Color warning = Color(0xFFB54708);
  static const Color success = accent;
  static const Color online  = accent;
  static const Color star    = Color(0xFFF59E0B);

  // Dégradés homepage
  static const LinearGradient brandGradient = LinearGradient(
    colors: [Color(0xFF22C55E), accentDp],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );
  static const Gradient storyRing = LinearGradient(
    colors: [Color(0xFF22C55E), accentSoft, accentDp],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );

  // Rayons (= Ent)
  static const double rSm = 10, rMd = 14, rLg = 16, rXl = 20, rPill = 28;

  // Espacements
  static const double s1 = 4, s2 = 8, s3 = 12, s4 = 16, s5 = 24, s6 = 32;
  static const double hitMin = 36;

  static List<BoxShadow> shadow(Color base, {double a = 0.05, double blur = 12, double y = 3}) =>
      [BoxShadow(color: base.withValues(alpha: a), blurRadius: blur, offset: Offset(0, y))];

  static bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color surface(BuildContext c) => isDark(c) ? const Color(0xFF0E0F11) : const Color(0xFFF4F8F5);
  static Color card(BuildContext c) => isDark(c) ? const Color(0xFF17181C) : Colors.white;
  static Color textMain(BuildContext c) => isDark(c) ? const Color(0xFFF5F6F7) : ink;
  static Color textSecondary(BuildContext c) => isDark(c) ? slateLt : slate;
  static Color border(BuildContext c) =>
      isDark(c) ? Colors.white.withValues(alpha: 0.07) : const Color(0xFFE7E9EE);
  static Color searchBg(BuildContext c) => isDark(c) ? inkSoft : const Color(0xFFF1F4F9);
}

// ════════════════════════════════════════════════════════════════════════════
// PROVIDERS (inchangés)
// ════════════════════════════════════════════════════════════════════════════
final _connRequestsProvider = StateProvider<List<ConnectionRequest>>((ref) => []);
final _connRequestsLoadingProvider = StateProvider<bool>((ref) => false);

// ═══════════════════════════════════════════════════════════════════════════
// VERRE DÉPOLI (= EntGlass)
// ════════════════════════════════════════════════════════════════════════════
class CtGlass extends StatelessWidget {
  final Widget child;
  final double radius;
  final double alpha;
  final double blur;
  final EdgeInsetsGeometry? padding;
  const CtGlass({super.key, required this.child, this.radius = Ct.rLg, this.alpha = 0.72, this.blur = 14, this.padding});

  @override
  Widget build(BuildContext context) {
    final dark = Ct.isDark(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: (dark ? Ct.inkSoft : Colors.white).withValues(alpha: dark ? math.min(alpha, 0.85) : alpha),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: dark ? Colors.white.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.9), width: 1),
            boxShadow: Ct.shadow(Ct.ink, a: dark ? 0.30 : 0.06),
          ),
          child: child,
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// LOGO THIX (= _ThixLogo homepage)
// ════════════════════════════════════════════════════════════════════════════
class _CtLogo extends StatelessWidget {
  final double size;
  const _CtLogo({this.size = 34});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(gradient: Ct.brandGradient, borderRadius: BorderRadius.circular(size * 0.32), boxShadow: Ct.shadow(Ct.accentDp, a: 0.35, blur: 10, y: 3)),
      child: Stack(children: [
        Center(child: Text('T', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: size * 0.54, height: 1))),
        Positioned(top: size * 0.16, right: size * 0.16, child: Container(width: size * 0.14, height: size * 0.14, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle))),
      ]),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// CONSTANTES (inchangées)
// ════════════════════════════════════════════════════════════════════════════
const int _kLoadMoreThresholdPx = 300;
const int _kLoadMoreThrottleMs = 500;
const int _kSearchDebounceMs = 300;
const int _kMaxChatNameLength = 80;
const int _kMaxPreviewLength = 140;
const int _kMaxPinned = 3;
const String _kCallsSeenKey = 'thix_chat_calls_seen_at_v1';
const String _kDraftPrefix = 'thix_chat_draft_v1_';

String _s(BuildContext ctx, String key, {List<String>? args, String? fb}) =>
    clS(ctx, key, args: args, fb: fb);

// ============================================================================
// PAGE
// ============================================================================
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
  static const int _filterCount = 6;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scroll.addListener(_onScroll);
    unawaited(_loadDrafts());
    unawaited(_loadCallsSeen());
    unawaited(_loadConnectionRequests());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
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

  // ==========================================================================
  // 🤝 DEMANDES DE CONNEXION (logique inchangée)
  // ==========================================================================
  Future<void> _loadConnectionRequests() async {
    try {
      ref.read(_connRequestsLoadingProvider.notifier).state = true;
      await ref.read(connectionsProvider.notifier).loadInitial();
      if (!mounted) return;
      final requests = ref.read(connectionsProvider).received;
      ref.read(_connRequestsProvider.notifier).state = requests;
    } catch (e) {
      debugPrint('[ChatList] ⚠️ connRequests: $e');
    } finally {
      if (mounted) ref.read(_connRequestsLoadingProvider.notifier).state = false;
    }
  }

  Future<void> _respondToRequest(ConnectionRequest req, bool accept) async {
    final id = req.id;
    final name = ChatListValidators.sanitize(req.sender?.displayName ?? '', maxLength: 30);
    HapticFeedback.mediumImpact();
    final current = ref.read(_connRequestsProvider);
    ref.read(_connRequestsProvider.notifier).state = current.where((r) => r.id != id).toList();
    try {
      final notifier = ref.read(connectionsProvider.notifier);
      bool success = false;
      if (accept) {
        success = await notifier.accept(id);
        if (success) {
          _showSuccess(_s(context, 'chatlist_request_accepted', fb: 'Vous êtes maintenant connecté(e) avec $name'));
        } else {
          _showError(_s(context, 'chatlist_request_error', fb: 'Échec de l’acceptation'));
        }
      } else {
        success = await notifier.reject(id);
        if (success) {
          _showInfo(_s(context, 'chatlist_request_declined', fb: 'Demande de $name refusée'));
        } else {
          _showError(_s(context, 'chatlist_request_error', fb: 'Échec du refus'));
        }
      }
      unawaited(ref.read(notificationCountersProvider.notifier).refresh());
    } catch (e) {
      debugPrint('[ChatList] ❌ respondToRequest: $e');
      _showError(_errMsg(e));
      unawaited(_loadConnectionRequests());
    }
  }

  // ==========================================================================
  // 🟢 AVATAR EN LIGNE — anneau story VERT (style homepage _StoryCircle)
  // ==========================================================================
  Widget _onlineAvatarNode({required String label, required String? avatarUrl, required VoidCallback onTap}) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: () { HapticFeedback.selectionClick(); onTap(); },
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 66,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Stack(clipBehavior: Clip.none, children: [
              Container(
                width: 56, height: 56,
                padding: const EdgeInsets.all(2.5),
                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: Ct.storyRing),
                child: Container(
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Ct.surface(context), width: 2)),
                  child: ClipOval(
                    child: avatarUrl != null
                        ? CachedNetworkImage(imageUrl: avatarUrl, fit: BoxFit.cover, memCacheWidth: 140,
                            placeholder: (_, __) => Container(color: Ct.mist),
                            errorWidget: (_, __, ___) => Container(color: Ct.accentPale, child: Center(child: Text(ChatListValidators.safeInitial(label), style: const TextStyle(color: Ct.accentDp, fontWeight: FontWeight.w800, fontSize: 16)))))
                        : Container(color: Ct.accentPale, child: Center(child: Text(ChatListValidators.safeInitial(label), style: const TextStyle(color: Ct.accentDp, fontWeight: FontWeight.w800, fontSize: 16)))),
                  ),
                ),
              ),
              Positioned(bottom: 1, right: 1, child: Container(width: 13, height: 13, decoration: BoxDecoration(color: Ct.online, shape: BoxShape.circle, border: Border.all(color: Ct.surface(context), width: 2)))),
            ]),
            const SizedBox(height: 4),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Ct.textMain(context))),
            const SizedBox(height: 3),
            Container(width: 6, height: 6, decoration: const BoxDecoration(color: Ct.online, shape: BoxShape.circle)),
          ]),
        ),
      ),
    );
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

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshAllCounters();
      ref.read(notificationCountersProvider.notifier).refresh(immediate: true);
    }
  }

  void _refreshAllCounters() {
    unawaited(ref.read(notificationCountersProvider.notifier).refresh().catchError((e) => debugPrint('[ChatList] ⚠️ Counters: $e')));
    unawaited(ref.read(chatListProvider.notifier).refresh(silent: true).catchError((e) => debugPrint('[ChatList] ⚠️ List: $e')));
    unawaited(ref.read(statusProvider.notifier).refresh().catchError((_) {}));
    unawaited(_loadDrafts());
    unawaited(_loadConnectionRequests());
  }

  void _scrollTop() {
    HapticFeedback.selectionClick();
    if (_scroll.hasClients) {
      _scroll.animateTo(0, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
    }
  }

  // ==========================================================================
  // APPELS MANQUÉS (inchangé)
  // ==========================================================================
  Future<void> _loadCallsSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ms = prefs.getInt(_kCallsSeenKey);
      if (ms != null && mounted) setState(() => _callsSeenAt = DateTime.fromMillisecondsSinceEpoch(ms));
    } catch (e) { debugPrint('[ChatList] ⚠️ loadCallsSeen: $e'); }
  }

  Future<void> _markCallsSeen() async {
    final now = DateTime.now();
    if (mounted) setState(() => _callsSeenAt = now);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kCallsSeenKey, now.millisecondsSinceEpoch);
    } catch (e) { debugPrint('[ChatList] ⚠️ markCallsSeen: $e'); }
  }

  bool _isMissedIncomingCall(ChatMessage m, String me) {
    final type = '${m.mediaType ?? ''}';
    if (type != 'call_audio' && type != 'call_video') return false;
    if (m.senderId == me) return false;
    return ChatListValidators.isMissedCallText(m.content);
  }

  int _derivedMissedCalls(List<ChatConversation> all, String me) {
    if (me.isEmpty) return 0;
    var n = 0;
    for (final c in all) {
      final m = c.lastMessage;
      if (m == null || !_isMissedIncomingCall(m, me)) continue;
      if (m.createdAt.isAfter(_callsSeenAt)) n++;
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
      setState(() { _drafts..clear()..addAll(map); });
    } catch (e) { debugPrint('[ChatList] ⚠️ loadDrafts: $e'); }
  }

  String _errMsg(Object e) {
    final m = e.toString().toLowerCase();
    if (m.contains('timeout')) return _s(context, 'chatlist_err_timeout');
    if (m.contains('network') || m.contains('socket')) return _s(context, 'chatlist_err_network');
    if (m.contains('permission') || m.contains('policy')) return _s(context, 'chatlist_err_denied');
    return _s(context, 'chatlist_err_generic');
  }

  Future<void> _guard(FutureOr<void> Function() fn) async {
    try { await fn(); } catch (e) {
      debugPrint('[ChatList] ❌ action error: $e');
      _showError(_errMsg(e));
    }
  }

  // ==========================================================================
  // 🔒 VERROU (inchangé)
  // ==========================================================================
  Future<bool> _defineLockPassword() async {
    final ok = await showDialog<bool>(context: context, builder: (_) => const DefinePasswordDialog());
    return ok == true;
  }

  Future<bool> _promptUnlock(ChatConversation conv) async {
    var bio = false;
    try { bio = await BiometricService.instance.isAvailable(); } catch (_) {}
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
      if (!unlocked) { _showInfo(_s(context, 'chatlist_locked_denied')); return; }
    }
    if (!mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(conversationId: conv.id, conversation: conv)));
    if (!mounted) return;
    _refreshAllCounters();
    unawaited(Future.delayed(const Duration(milliseconds: 350), _loadDrafts));
  }

  Future<void> _openNotebook() async {
    HapticFeedback.selectionClick();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      final saved = await showModalBottomSheet<bool>(
        context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
        builder: (_) => NotebookSheet(prefs: prefs),
      );
      if (saved == true) _showSuccess(_s(context, 'chatlist_notebook_saved'));
    } catch (e) { _showError(_errMsg(e)); }
  }

  // ==========================================================================
  // NAVIGATION (inchangée)
  // ==========================================================================
  void _navigateTo(int idx) {
    HapticFeedback.lightImpact();
    final counters = ref.read(notificationCountersProvider.notifier);
    switch (idx) {
      case 0:
        context.pushNamed('connections').then((_) { if (mounted) _refreshAllCounters(); });
        break;
      case 1:
        setState(() => _selectedNav = idx);
        break;
      case 2:
        counters.clearMissedCalls();
        unawaited(_markCallsSeen());
        Navigator.push(context, MaterialPageRoute(builder: (_) => const CallHistoryPage())).then((_) { if (mounted) _refreshAllCounters(); });
        break;
      case 3:
        Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatSettingsPage())).then((_) { if (mounted) _refreshAllCounters(); });
        break;
    }
  }

  void _goToHomepage() => context.go('/');

  Future<void> _markAllAsRead() async {
    final convs = ref.read(chatListProvider).all.where((c) => c.unreadCount > 0).take(30).toList();
    if (convs.isEmpty) { _showInfo(_s(context, 'chatlist_nothing_unread')); return; }
    await _guard(() async {
      for (final c in convs) { await ref.read(chatListProvider.notifier).markAsRead(c.id); }
    });
    _showSuccess(_s(context, 'chatlist_all_read'));
  }

  Widget _notifTile(BuildContext ctx, {required IconData icon, required Color color, required String title, required String subtitle, required VoidCallback onTap}) {
    return Semantics(
      button: true,
      label: title,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: Ct.s5, vertical: Ct.s3),
        leading: Container(
          width: Ct.hitMin + 8, height: Ct.hitMin + 8,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(Ct.rMd)),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(title, style: ThixPolicy.titleStyle.copyWith(fontWeight: ThixPolicy.bold, fontSize: 15, color: Ct.textMain(ctx))),
        subtitle: Padding(padding: const EdgeInsets.only(top: 3), child: Text(subtitle, style: ThixPolicy.bodySmallStyle.copyWith(color: Ct.textSecondary(ctx)))),
        trailing: Icon(Icons.chevron_right_rounded, color: Ct.textSecondary(ctx)),
        onTap: onTap,
      ),
    );
  }

  void _openNotifications(int pending, int missedCalls, int newConnections) {
    HapticFeedback.selectionClick();
    final totalUnread = ref.read(chatListProvider).totalUnread;
    final empty = pending == 0 && totalUnread == 0 && missedCalls == 0 && newConnections == 0;
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
      builder: (ctx) => Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.62),
        decoration: BoxDecoration(color: Ct.card(ctx), borderRadius: const BorderRadius.vertical(top: Radius.circular(26)), boxShadow: Ct.shadow(Ct.ink, a: 0.25, blur: 24, y: -4)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: Ct.s3),
          Container(width: 36, height: 4, decoration: BoxDecoration(color: Ct.slateLt.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(4))),
          Padding(
            padding: const EdgeInsets.fromLTRB(Ct.s5, Ct.s4, Ct.s5, Ct.s4),
            child: Row(children: [
              Container(padding: const EdgeInsets.all(Ct.s2), decoration: BoxDecoration(color: Ct.accentPale, borderRadius: BorderRadius.circular(Ct.rSm)), child: const Icon(Icons.notifications_rounded, color: Ct.accentDp, size: 20)),
              const SizedBox(width: Ct.s3),
              Text(_s(ctx, 'chatlist_notifications'), style: ThixPolicy.h3Style.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.3, color: Ct.textMain(ctx))),
            ]),
          ),
          Divider(height: 1, color: Ct.border(ctx)),
          Flexible(
            child: ListView(shrinkWrap: true, children: [
              if (newConnections > 0)
                _notifTile(ctx, icon: Icons.person_add_alt_1_rounded, color: Ct.accent,
                  title: _s(ctx, 'chatlist_new_connections', args: ['$newConnections']),
                  subtitle: _s(ctx, 'chatlist_see_in_list', fb: 'Voir dans la liste des discussions'),
                  onTap: () => Navigator.pop(ctx)),
              if (pending > 0)
                _notifTile(ctx, icon: Icons.swap_vert_rounded, color: Ct.danger,
                  title: _s(ctx, 'chatlist_pending_escalations'), subtitle: _s(ctx, 'chatlist_requires_action'),
                  onTap: () { Navigator.pop(ctx); context.pushNamed('chatEscalationReceived'); }),
              if (missedCalls > 0)
                _notifTile(ctx, icon: Icons.call_missed_rounded, color: Ct.danger,
                  title: _s(ctx, 'chatlist_missed_calls', args: ['$missedCalls']), subtitle: _s(ctx, 'chatlist_tap_to_view'),
                  onTap: () { Navigator.pop(ctx); _navigateTo(2); }),
              if (totalUnread > 0)
                _notifTile(ctx, icon: Icons.done_all_rounded, color: Ct.accentDp,
                  title: _s(ctx, 'chatlist_mark_all_read'), subtitle: '$totalUnread ${_s(ctx, 'chatlist_unread_label')}',
                  onTap: () { Navigator.pop(ctx); _markAllAsRead(); }),
              if (empty)
                Padding(padding: const EdgeInsets.symmetric(vertical: 48), child: Center(child: Text(_s(ctx, 'chatlist_no_recent'), style: ThixPolicy.bodyStyle.copyWith(color: Ct.textSecondary(ctx))))),
            ]),
          ),
          const SizedBox(height: Ct.s5),
        ]),
      ),
    );
  }

  void _showCreateMenu() {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.fromLTRB(Ct.s5, Ct.s3, Ct.s5, Ct.s6 + MediaQuery.of(ctx).padding.bottom),
        decoration: BoxDecoration(color: Ct.card(ctx), borderRadius: const BorderRadius.vertical(top: Radius.circular(26)), boxShadow: Ct.shadow(Ct.ink, a: 0.25, blur: 24, y: -4)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 36, height: 4, decoration: BoxDecoration(color: Ct.slateLt.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(4))),
          const SizedBox(height: Ct.s5),
          _sheetOpt(ctx, Icons.chat_bubble_outline_rounded, _s(ctx, 'chatlist_new_discussion'), _s(ctx, 'chatlist_start_private'),
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NewConversationPage()))),
          const SizedBox(height: Ct.s3),
          _sheetOpt(ctx, Icons.group_add_outlined, _s(ctx, 'chatlist_create_group'), _s(ctx, 'chatlist_collaborate_team'),
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GroupCreatePage()))),
        ]),
      ),
    );
  }

  Widget _sheetOpt(BuildContext ctx, IconData icon, String title, String subtitle, VoidCallback tap) {
    return Semantics(
      button: true,
      label: title,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () { Navigator.pop(context); HapticFeedback.selectionClick(); tap(); },
          borderRadius: BorderRadius.circular(Ct.rLg),
          child: Container(
            padding: const EdgeInsets.all(Ct.s4),
            decoration: BoxDecoration(color: Ct.surface(ctx), border: Border.all(color: Ct.border(ctx)), borderRadius: BorderRadius.circular(Ct.rLg)),
            child: Row(children: [
              Container(width: Ct.hitMin + 8, height: Ct.hitMin + 8, decoration: BoxDecoration(color: Ct.accentPale, borderRadius: BorderRadius.circular(Ct.rMd)), child: Icon(icon, size: 22, color: Ct.accentDp)),
              const SizedBox(width: Ct.s4),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: ThixPolicy.titleStyle.copyWith(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: -0.2, color: Ct.textMain(ctx))),
                const SizedBox(height: 2),
                Text(subtitle, style: ThixPolicy.bodySmallStyle.copyWith(fontSize: 12, fontWeight: ThixPolicy.medium, color: Ct.textSecondary(ctx))),
              ])),
              const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Ct.accent),
            ]),
          ),
        ),
      ),
    );
  }

  // ==========================================================================
  // APERÇU (logique inchangée — couleurs vertes)
  // ==========================================================================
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
    final unread = conv.unreadCount > 0;
    if (type == 'system_screenshot') {
      return ChatListPreview(_s(ctx, 'chatlist_screenshot', fb: 'Capture d’écran effectuée'), icon: Icons.screenshot_rounded, color: Ct.warning);
    }
    if (type == 'call_audio' || type == 'call_video') {
      final video = type == 'call_video';
      if (ChatListValidators.isMissedCallText(m.content)) {
        return ChatListPreview(_s(ctx, video ? 'chatlist_call_missed_video' : 'chatlist_call_missed'), icon: Icons.call_missed_rounded, color: Ct.danger, strong: unread);
      }
      if (m.senderId == me) return ChatListPreview(_s(ctx, 'chatlist_call_outgoing'), icon: Icons.call_made_rounded, color: Ct.success);
      return ChatListPreview(_s(ctx, 'chatlist_call_incoming'), icon: Icons.call_received_rounded, color: Ct.slate);
    }
    if (type == 'image') return ChatListPreview(_s(ctx, 'chatlist_photo'), icon: Icons.photo_camera_rounded);
    if (type == 'video') return ChatListPreview(_s(ctx, 'chatlist_video'), icon: Icons.videocam_rounded);
    if (type == 'audio') return ChatListPreview(_s(ctx, 'chatlist_audio_message'), icon: Icons.mic_rounded);
    if (type == 'sticker') return ChatListPreview(_s(ctx, 'chatlist_sticker'), icon: Icons.emoji_emotions_outlined);
    final raw = m.content;
    if (type == 'file') {
      final name = ChatListValidators.sanitize(m.mediaName ?? raw, maxLength: 60, singleLine: true);
      return ChatListPreview(name.isEmpty ? '—' : name, icon: Icons.insert_drive_file_rounded);
    }
    if (raw.isEmpty) return ChatListPreview(_s(ctx, 'chatlist_new_conversation'));
    if (ChatListValidators.isEncrypted(raw)) return ChatListPreview(_s(ctx, 'chatlist_protected_message'), icon: Icons.lock_rounded);
    if (ChatListValidators.isImageFile(raw)) return ChatListPreview(_s(ctx, 'chatlist_photo'), icon: Icons.photo_camera_rounded);
    if (ChatListValidators.isVideoFile(raw)) return ChatListPreview(_s(ctx, 'chatlist_video'), icon: Icons.videocam_rounded);
    if (ChatListValidators.isAudioFile(raw)) return ChatListPreview(_s(ctx, 'chatlist_audio_message'), icon: Icons.mic_rounded);
    if (raw.contains('PRODUCT_REF')) return ChatListPreview(_s(ctx, 'chatlist_product', fb: 'Produit partagé'), icon: Icons.shopping_bag_outlined);
    return ChatListPreview(ChatListValidators.sanitize(raw, maxLength: _kMaxPreviewLength, singleLine: true));
  }

  bool _isEscalationPending(ChatConversation conv) =>
      conv.isEscalation && (conv.unreadCount > 0 || (conv.escalatedByName?.isNotEmpty ?? false));

  // ==========================================================================
  // MENU CONTEXTUEL (logique inchangée — habillage vert)
  // ==========================================================================
  void _showContextMenu(ChatConversation conv) {
    HapticFeedback.mediumImpact();
    final notifier = ref.read(chatListProvider.notifier);
    final avatar = ChatListValidators.sanitizeUrl(conv.displayAvatar);
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
      builder: (ctx) => Container(
        padding: EdgeInsets.fromLTRB(Ct.s5, Ct.s3, Ct.s5, Ct.s6 + MediaQuery.of(ctx).padding.bottom),
        decoration: BoxDecoration(color: Ct.card(ctx), borderRadius: const BorderRadius.vertical(top: Radius.circular(26)), boxShadow: Ct.shadow(Ct.ink, a: 0.25, blur: 24, y: -4)),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 36, height: 4, decoration: BoxDecoration(color: Ct.slateLt.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: Ct.s4),
            Row(children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: Ct.storyRing),
                child: CircleAvatar(
                  radius: 24, backgroundColor: Ct.accentPale,
                  backgroundImage: avatar != null ? CachedNetworkImageProvider(avatar) : null,
                  child: avatar == null ? Text(ChatListValidators.safeInitial(conv.displayName), style: ThixPolicy.h3Style.copyWith(color: Ct.accentDp)) : null,
                ),
              ),
              const SizedBox(width: Ct.s3),
              Expanded(child: Text(ChatListValidators.sanitize(conv.displayName, maxLength: 40), style: ThixPolicy.titleStyle.copyWith(fontWeight: FontWeight.w900, fontSize: 16, color: Ct.textMain(ctx)), maxLines: 1, overflow: TextOverflow.ellipsis)),
            ]),
            const SizedBox(height: Ct.s4),
            Divider(height: 1, color: Ct.border(ctx)),
            const SizedBox(height: Ct.s2),
            _ctxItem(ctx,
              icon: conv.isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
              label: conv.isPinned ? _s(ctx, 'chatlist_unpin') : _s(ctx, 'chatlist_pin'),
              subtitle: conv.isPinned ? _s(ctx, 'chatlist_unpin_subtitle') : _s(ctx, 'chatlist_pin_subtitle', args: ['$_kMaxPinned']),
              color: Ct.accent,
              enabled: !conv.isPinned ? ref.read(chatListProvider).canPin : true,
              onTap: () { Navigator.pop(ctx); _guard(() => notifier.togglePin(conv.id)); }),
            _ctxItem(ctx,
              icon: conv.isArchived ? Icons.unarchive_rounded : Icons.archive_outlined,
              label: conv.isArchived ? _s(ctx, 'chatlist_unarchive') : _s(ctx, 'chatlist_archive'),
              subtitle: conv.isArchived ? _s(ctx, 'chatlist_unarchive_subtitle') : _s(ctx, 'chatlist_archive_subtitle'),
              color: Ct.accentDp,
              onTap: () { Navigator.pop(ctx); _guard(() => notifier.toggleArchive(conv.id)); }),
            _ctxItem(ctx,
              icon: conv.isCurrentlyMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
              label: conv.isCurrentlyMuted ? _s(ctx, 'chatlist_unmute') : _s(ctx, 'chatlist_mute'),
              subtitle: conv.isCurrentlyMuted ? _s(ctx, 'chatlist_mute_remaining', args: [conv.muteRemainingText]) : _s(ctx, 'chatlist_mute_choose'),
              color: conv.isCurrentlyMuted ? Ct.success : Ct.warning,
              onTap: () {
                Navigator.pop(ctx);
                if (conv.isCurrentlyMuted) { _guard(() => notifier.toggleMute(conv.id)); }
                else { _showMuteDurationPicker(conv.id); }
              }),
            _ctxItem(ctx,
              icon: conv.isLocked ? Icons.lock_rounded : Icons.lock_outline_rounded,
              label: conv.isLocked ? _s(ctx, 'chatlist_unlock') : _s(ctx, 'chatlist_lock'),
              subtitle: conv.isLocked ? _s(ctx, 'chatlist_unlock_subtitle') : _s(ctx, 'chatlist_lock_subtitle_pwd'),
              color: Ct.danger,
              onTap: () async {
                Navigator.pop(ctx);
                if (conv.isLocked) {
                  final ok = await _promptUnlock(conv);
                  if (!ok) { _showInfo(_s(context, 'chatlist_locked_denied')); return; }
                  await _guard(() => notifier.toggleLock(conv.id));
                  return;
                }
                if (!await ChatLockVault.hasPassword()) {
                  final defined = await _defineLockPassword();
                  if (!defined) return;
                }
                if (!mounted) return;
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dctx) => AlertDialog(
                    backgroundColor: Ct.card(dctx),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Ct.rLg)),
                    title: Text(_s(dctx, 'chatlist_lock_confirm_title'), style: ThixPolicy.titleStyle.copyWith(color: Ct.textMain(dctx))),
                    content: Text(_s(dctx, 'chatlist_lock_confirm_message_pwd'), style: ThixPolicy.bodyStyle.copyWith(color: Ct.textSecondary(dctx))),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(dctx, false), child: Text(_s(dctx, 'common_cancel'))),
                      ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Ct.danger), onPressed: () => Navigator.pop(dctx, true), child: Text(_s(dctx, 'chatlist_lock'), style: const TextStyle(color: Colors.white))),
                    ],
                  ),
                );
                if (confirmed != true) return;
                await _guard(() => notifier.toggleLock(conv.id));
              }),
            if (conv.unreadCount == 0)
              _ctxItem(ctx,
                icon: Icons.mark_unread_chat_alt_rounded,
                label: _s(ctx, 'chatlist_mark_unread'),
                subtitle: _s(ctx, 'chatlist_mark_unread_subtitle'),
                color: Ct.accent,
                onTap: () { Navigator.pop(ctx); _guard(() => notifier.markAsUnread(conv.id)); }),
            Divider(height: 1, color: Ct.border(ctx)),
            _ctxItem(ctx,
              icon: Icons.delete_outline_rounded,
              label: _s(ctx, 'chatlist_delete'),
              subtitle: _s(ctx, 'chatlist_delete_subtitle'),
              color: Ct.danger,
              onTap: () async { Navigator.pop(ctx); await _confirmAndDeleteSingle(conv); }),
          ]),
        ),
      ),
    );
  }

  Widget _ctxItem(BuildContext ctx, {required IconData icon, required String label, required String subtitle, required Color color, required VoidCallback onTap, bool enabled = true}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(Ct.rMd),
        child: Opacity(
          opacity: enabled ? 1.0 : 0.4,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: Ct.s2),
            child: Row(children: [
              Container(width: Ct.hitMin + 4, height: Ct.hitMin + 4, decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(Ct.rMd)), child: Icon(icon, color: color, size: 20)),
              const SizedBox(width: Ct.s3),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: ThixPolicy.titleStyle.copyWith(fontSize: 15, fontWeight: ThixPolicy.bold, color: enabled ? Ct.textMain(ctx) : Ct.textSecondary(ctx))),
                const SizedBox(height: 2),
                Text(subtitle, style: ThixPolicy.captionStyle.copyWith(fontSize: 12, color: Ct.textSecondary(ctx))),
              ])),
            ]),
          ),
        ),
      ),
    );
  }

  void _showMuteDurationPicker(String convId) {
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.fromLTRB(Ct.s5, Ct.s3, Ct.s5, Ct.s6 + MediaQuery.of(ctx).padding.bottom),
        decoration: BoxDecoration(color: Ct.card(ctx), borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 36, height: 4, decoration: BoxDecoration(color: Ct.slateLt.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(4))),
          const SizedBox(height: Ct.s4),
          Text(_s(ctx, 'chatlist_mute_title'), style: ThixPolicy.titleStyle.copyWith(fontWeight: FontWeight.w900, fontSize: 16, color: Ct.textMain(ctx))),
          const SizedBox(height: Ct.s4),
          _muteOption(ctx, _s(ctx, 'chatlist_mute_8h'), const Duration(hours: 8), convId),
          _muteOption(ctx, _s(ctx, 'chatlist_mute_1w'), const Duration(days: 7), convId),
          _muteOption(ctx, _s(ctx, 'chatlist_mute_forever'), null, convId),
        ]),
      ),
    );
  }

  Widget _muteOption(BuildContext ctx, String label, Duration? duration, String convId) {
    return ListTile(
      title: Text(label, style: ThixPolicy.titleStyle.copyWith(color: Ct.textMain(ctx))),
      leading: const Icon(Icons.timer_outlined, color: Ct.accentDp),
      onTap: () async {
        Navigator.pop(ctx);
        await _guard(() => ref.read(chatListProvider.notifier).toggleMute(convId, duration: duration));
        _showSuccess(_s(context, 'chatlist_muted_success'));
      },
    );
  }

  Future<void> _confirmAndDeleteSingle(ChatConversation conv) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Ct.card(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Ct.rLg)),
        title: Text(_s(ctx, 'chatlist_delete_title'), style: ThixPolicy.titleStyle.copyWith(color: Ct.textMain(ctx))),
        content: Text(_s(ctx, 'chatlist_delete_message'), style: ThixPolicy.bodyStyle.copyWith(color: Ct.textSecondary(ctx))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(_s(ctx, 'common_cancel'))),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Ct.danger), onPressed: () => Navigator.pop(ctx, true), child: Text(_s(ctx, 'common_delete'), style: const TextStyle(color: Colors.white))),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final notifier = ref.read(chatListProvider.notifier);
    await _guard(() async {
      notifier.toggleSelection(conv.id);
      await notifier.bulkDelete();
    });
    _showSuccess(_s(context, 'chatlist_deleted'));
    _refreshAllCounters();
  }

  // ==========================================================================
  // BARRE D'ACTIONS GROUPÉES (verte)
  // ==========================================================================
  Widget _buildBulkActionsBar() {
    final state = ref.watch(chatListProvider);
    final notifier = ref.read(chatListProvider.notifier);
    return Positioned(
      bottom: 16 + MediaQuery.of(context).padding.bottom,
      left: 16, right: 16,
      child: CtGlass(
        radius: 22, alpha: 0.96,
        padding: const EdgeInsets.symmetric(horizontal: Ct.s4, vertical: Ct.s2),
        child: Row(children: [
          Expanded(child: Text(_s(context, 'chatlist_selected_count', args: ['${state.selectedIds.length}']), style: ThixPolicy.titleStyle.copyWith(fontWeight: FontWeight.w900, color: Ct.textMain(context)))),
          IconButton(
            icon: const Icon(Icons.archive_outlined, color: Ct.accentDp),
            tooltip: _s(context, 'chatlist_archive'),
            onPressed: () async { await _guard(() => notifier.bulkArchive()); _showSuccess(_s(context, 'chatlist_bulk_archived')); },
          ),
          IconButton(
            icon: const Icon(Icons.done_all_rounded, color: Ct.accent),
            tooltip: _s(context, 'chatlist_mark_read'),
            onPressed: () async { await _guard(() => notifier.bulkMarkAsRead()); _showSuccess(_s(context, 'chatlist_bulk_marked_read')); },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Ct.danger),
            tooltip: _s(context, 'chatlist_delete'),
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: Ct.card(ctx),
                  title: Text(_s(ctx, 'chatlist_delete_title')),
                  content: Text(_s(ctx, 'chatlist_bulk_delete_confirm', args: ['${state.selectedIds.length}'])),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(_s(ctx, 'common_cancel'))),
                    ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Ct.danger), onPressed: () => Navigator.pop(ctx, true), child: Text(_s(ctx, 'common_delete'), style: const TextStyle(color: Colors.white))),
                  ],
                ),
              );
              if (confirmed == true) { await _guard(() => notifier.bulkDelete()); _showSuccess(_s(context, 'chatlist_bulk_deleted')); }
            },
          ),
          IconButton(icon: Icon(Icons.close_rounded, color: Ct.textSecondary(context)), tooltip: _s(context, 'common_cancel'), onPressed: () => notifier.exitSelectionMode()),
        ]),
      ),
    );
  }

  // ==========================================================================
  // SNACKBARS (pilules vertes / ink / live — style homepage)
  // ==========================================================================
  void _snack(String message, Color bg, {IconData? icon, Duration? duration}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Row(children: [
          if (icon != null) ...[Icon(icon, color: Colors.white, size: 18), const SizedBox(width: Ct.s2)],
          Expanded(child: Text(message)),
        ]),
        backgroundColor: bg,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Ct.rPill)),
        duration: duration ?? const Duration(milliseconds: 2200),
      ));
  }

  void _showSuccess(String m) => _snack(m, Ct.accent, icon: Icons.check_circle_rounded);
  void _showError(String m) { HapticFeedback.lightImpact(); _snack(m, Ct.danger, icon: Icons.error_outline_rounded, duration: const Duration(seconds: 3)); }
  void _showInfo(String m) => _snack(m, Ct.ink, duration: const Duration(seconds: 1));

  void _showUndo(String message, VoidCallback onUndo) {
    if (!mounted) return;
    final m = ScaffoldMessenger.of(context);
    m.hideCurrentSnackBar();
    m.showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: Ct.ink,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Ct.rPill)),
      duration: const Duration(seconds: 4),
      action: SnackBarAction(label: _s(context, 'chatlist_undo'), textColor: Ct.accentSoft, onPressed: onUndo),
    ));
  }

  void _onSearchChanged(String v) {
    _searchDebounce?.cancel();
    setState(() {});
    _searchDebounce = Timer(const Duration(milliseconds: _kSearchDebounceMs), () {
      if (!mounted) return;
      ref.read(chatListProvider.notifier).search(ChatListValidators.sanitize(v, maxLength: 100, singleLine: true));
    });
  }

  // ==========================================================================
  // 🤝 DEMANDES DE CONNEXION (compactes, masquées si vide — vert)
  // ==========================================================================
  Widget _buildConnectionRequests() {
    final requests = ref.watch(_connRequestsProvider);
    if (requests.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(Ct.s5, Ct.s2, Ct.s5, Ct.s2),
        child: Row(children: [
          Container(padding: const EdgeInsets.all(Ct.s2 - 1), decoration: const BoxDecoration(color: Ct.accentPale, shape: BoxShape.circle), child: const Icon(Icons.person_add_alt_1_rounded, size: 14, color: Ct.accentDp)),
          const SizedBox(width: Ct.s2),
          Text(_s(context, 'chatlist_connection_requests', fb: 'Demandes de connexion'), style: ThixPolicy.titleStyle.copyWith(fontWeight: FontWeight.w900, fontSize: 13.5, letterSpacing: 0.2, color: Ct.textMain(context))),
          const SizedBox(width: Ct.s2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: Ct.s2, vertical: 2),
            decoration: BoxDecoration(color: Ct.accentPale, borderRadius: BorderRadius.circular(Ct.rPill)),
            child: Text('${requests.length}', style: ThixPolicy.microStyle.copyWith(fontWeight: FontWeight.w900, color: Ct.accentDp, fontSize: 11)),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () => context.pushNamed('connections'),
            child: Text(_s(context, 'chatlist_see_all', fb: 'Tout voir'), style: ThixPolicy.captionStyle.copyWith(fontWeight: FontWeight.w800, color: Ct.accent, decoration: TextDecoration.underline, decorationColor: Ct.accent)),
          ),
        ]),
      ),
      SizedBox(
        height: 100,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Ct.s5),
          itemCount: requests.length,
          separatorBuilder: (_, __) => const SizedBox(width: Ct.s3),
          itemBuilder: (c, i) => _ConnectionRequestCard(
            request: requests[i],
            onAccept: () => _respondToRequest(requests[i], true),
            onDecline: () => _respondToRequest(requests[i], false),
          ),
        ),
      ),
      const SizedBox(height: Ct.s2),
    ]);
  }

  // ==========================================================================
  // 📁 LIGNE « ARCHIVÉES » (verte)
  // ==========================================================================
  Widget _buildArchivedEntry({required int count, required bool inArchive}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Ct.s5, Ct.s2, Ct.s5, Ct.s2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(Ct.rMd),
          onTap: () {
            HapticFeedback.selectionClick();
            if (_onlyEscalations) setState(() => _onlyEscalations = false);
            ref.read(chatListProvider.notifier).setFilter(inArchive ? ChatFilter.all : ChatFilter.archived);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: Ct.s4, vertical: Ct.s3),
            decoration: BoxDecoration(color: Ct.card(context), borderRadius: BorderRadius.circular(Ct.rMd), border: Border.all(color: Ct.border(context)), boxShadow: Ct.shadow(Ct.ink, a: 0.04, blur: 8, y: 2)),
            child: Row(children: [
              Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: Ct.accentPale, borderRadius: BorderRadius.circular(9)), child: Icon(inArchive ? Icons.arrow_back_rounded : Icons.archive_outlined, size: 15, color: Ct.accentDp)),
              const SizedBox(width: Ct.s3),
              Expanded(child: Text(inArchive ? _s(context, 'chatlist_back_to_chats', fb: 'Retour aux discussions') : _s(context, 'chatlist_archived_row', fb: 'Archivées'), style: ThixPolicy.titleStyle.copyWith(fontWeight: FontWeight.w800, fontSize: 14, color: Ct.textMain(context)))),
              if (!inArchive && count > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: Ct.s2 + 2, vertical: 2),
                  decoration: BoxDecoration(color: Ct.accentPale, borderRadius: BorderRadius.circular(Ct.rPill)),
                  child: Text('$count', style: ThixPolicy.microStyle.copyWith(fontWeight: FontWeight.w900, color: Ct.accentDp, fontSize: 11)),
                ),
              if (!inArchive) ...[const SizedBox(width: Ct.s2), Icon(Icons.chevron_right_rounded, size: 20, color: Ct.textSecondary(context))],
            ]),
          ),
        ),
      ),
    );
  }

  // ==========================================================================
  // BUILD
  // ==========================================================================
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(chatListProvider);
    final counters = ref.watch(notificationCountersProvider);

    ref.listen<NotificationCounters>(notificationCountersProvider, (previous, next) {
      if (!mounted) return;
      final prev = previous?.newConnections ?? 0;
      final now = next.newConnections;
      if (now > prev && now > 0) {
        HapticFeedback.mediumImpact();
        unawaited(_loadConnectionRequests());
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Row(children: [
              const Icon(Icons.person_add_rounded, color: Colors.white, size: 20),
              const SizedBox(width: Ct.s3),
              Expanded(child: Text(_s(context, 'chatlist_new_connections', args: ['$now']), style: const TextStyle(fontSize: 14))),
            ]),
            backgroundColor: Ct.ink,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Ct.rPill)),
            duration: const Duration(seconds: 4),
            action: SnackBarAction(label: _s(context, 'chatlist_network'), textColor: Ct.accentSoft, onPressed: () => _navigateTo(0)),
          ));
      }
    });

    final currentUser = ref.watch(authControllerProvider).value;
    final currentUserName = ChatListValidators.sanitize(currentUser?.displayName ?? '', maxLength: _kMaxChatNameLength);
    final currentUserId = currentUser?.id ?? '';
    final currentUserPhoto = ChatListValidators.sanitizeUrl(currentUser?.photoUrl);

    final onlineUserIds = ref.watch(presenceProvider);
    final missedCalls = math.max(counters.missedCalls, _derivedMissedCalls(state.all, currentUserId));
    final newConnections = counters.newConnections;

    final seen = <String>{};
    final onlineContacts = <ChatConversation>[];
    for (final c in state.filtered) {
      if (c.isGroup || c.isLocked) continue;
      final oid = c.participantIds.firstWhere((id) => id != currentUserId, orElse: () => '');
      if (oid.isNotEmpty && onlineUserIds.onlineUserIds.contains(oid) && seen.add(oid)) onlineContacts.add(c);
    }

    final bellBadge = state.pendingEscalations > 0 || state.totalUnread > 0 || missedCalls > 0 || newConnections > 0;
    final searching = _searchCtrl.text.trim().isNotEmpty;
    final inArchive = state.filterIndex == ChatFilter.archived;
    final showArchivedEntry = !searching && !_onlyEscalations &&
        (inArchive || (state.filterIndex == ChatFilter.all && state.archivedCount > 0));
    final isDark = Ct.isDark(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (state.isSelectionMode) {
          ref.read(chatListProvider.notifier).exitSelectionMode();
        } else if (_selectedNav != 1) {
          setState(() => _selectedNav = 1);
        } else {
          _goToHomepage();
        }
      },
      child: Scaffold(
        backgroundColor: Ct.surface(context),
        // ✅ Nav bottom VERTE style homepage (FAB central gradient)
        bottomNavigationBar: state.isSelectionMode
            ? null
            : _CtBottomNav(
                selected: _selectedNav,
                networkBadge: newConnections,
                chatBadge: state.totalUnread,
                callsBadge: missedCalls,
                onTap: _navigateTo,
                onCreate: _showCreateMenu,
                onDoubleTapChats: _scrollTop,
              ),
        body: Stack(children: [
          // ✅ Lavage dégradé VERT en haut (= homepage)
          Positioned(
            top: 0, left: 0, right: 0, height: 250,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: isDark ? const [Color(0xFF12271C), Color(0xFF0E0F11)] : const [Color(0xFFDCFCE7), Color(0xFFEFF7F0), Color(0xFFF4F8F5)],
                  stops: const [0.0, 0.6, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            top: -60, right: -60,
            child: Container(width: 200, height: 200, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Ct.accentSoft.withValues(alpha: isDark ? 0.10 : 0.25), Colors.transparent]))),
          ),
          state.isLoading
              ? const Center(child: CircularProgressIndicator(color: Ct.accent, strokeWidth: 3))
              : RefreshIndicator(
                  color: Ct.accent,
                  backgroundColor: Ct.card(context),
                  onRefresh: () async { HapticFeedback.selectionClick(); _refreshAllCounters(); },
                  child: CustomScrollView(
                    controller: _scroll,
                    physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                    slivers: [
                      // ── App bar verre (= header homepage) ──
                      SliverAppBar(
                        pinned: true,
                        expandedHeight: kToolbarHeight + 20,
                        backgroundColor: Colors.transparent,
                        elevation: 0,
                        scrolledUnderElevation: 0,
                        flexibleSpace: ClipRect(
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                            child: Container(
                              decoration: BoxDecoration(
                                color: (isDark ? Ct.ink : Colors.white).withValues(alpha: isDark ? 0.82 : 0.88),
                                border: Border(bottom: BorderSide(color: Ct.border(context), width: 1)),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: Ct.s4),
                              alignment: Alignment.bottomCenter,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 10.0),
                                child: Row(children: [
                                  const _CtLogo(size: 32),
                                  const SizedBox(width: Ct.s2 + 2),
                                  Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.center, children: [
                                    Text('THIX', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 1.2, color: Ct.textMain(context))),
                                    const SizedBox(width: 4),
                                    Container(width: 7, height: 7, decoration: const BoxDecoration(color: Ct.accent, shape: BoxShape.circle)),
                                    const SizedBox(width: 5),
                                    Text('Chat', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w300, letterSpacing: 0.4, color: Ct.textSecondary(context))),
                                  ]),
                                  const Spacer(),
                                  _AppBarBtn(icon: Icons.swap_vert_rounded, semanticsLabel: _s(context, 'chatlist_escalations'), badge: state.pendingEscalations > 0, onTap: () => context.pushNamed('chatEscalationReceived')),
                                  const SizedBox(width: Ct.s2),
                                  _AppBarBtn(icon: Icons.menu_book_outlined, semanticsLabel: _s(context, 'chatlist_notebook'), onTap: _openNotebook),
                                  const SizedBox(width: Ct.s2),
                                  _AppBarBtn(icon: Icons.notifications_none_rounded, semanticsLabel: _s(context, 'chatlist_notifications'), badge: bellBadge, onTap: () => _openNotifications(state.pendingEscalations, missedCalls, newConnections)),
                                ]),
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Status (widget partagé conservé)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(Ct.s5, Ct.s3, Ct.s5, Ct.s3),
                          child: StatusStoryRow(currentUserId: currentUserId, currentUserAvatar: currentUserPhoto, currentUserName: currentUserName),
                        ),
                      ),
                      SliverToBoxAdapter(child: _buildSearchBarGlass()),
                      // ── En ligne (anneaux story verts) ──
                      if (onlineContacts.isNotEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(Ct.s5, Ct.s3, Ct.s5, Ct.s3),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                Container(width: 6, height: 6, decoration: const BoxDecoration(color: Ct.online, shape: BoxShape.circle)),
                                const SizedBox(width: 6),
                                Text('En ligne', style: TextStyle(color: Ct.textMain(context), fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: -0.2)),
                              ]),
                              const SizedBox(height: Ct.s3),
                              SizedBox(
                                height: 86,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: onlineContacts.length,
                                  separatorBuilder: (_, __) => const SizedBox(width: Ct.s3),
                                  itemBuilder: (c, i) {
                                    final conv = onlineContacts[i];
                                    final label = ChatListValidators.sanitize(conv.displayName.split(' ').first, maxLength: 20);
                                    return _onlineAvatarNode(
                                      label: label.isEmpty ? '?' : label,
                                      avatarUrl: ChatListValidators.sanitizeUrl(conv.displayAvatar),
                                      onTap: () => _openConversation(conv),
                                    );
                                  },
                                ),
                              ),
                            ]),
                          ),
                        ),
                      SliverToBoxAdapter(child: _buildConnectionRequests()),
                      if (state.pendingEscalations > 0)
                        SliverToBoxAdapter(child: _buildEscalationBanner(state.pendingEscalations)),
                      SliverToBoxAdapter(child: _buildFilters(state.filterIndex, state.totalUnread, state.archivedCount)),
                      if (state.totalUnread > 0 && state.filterIndex == 0 && !_onlyEscalations)
                        SliverToBoxAdapter(child: _buildUnreadStrip(state.totalUnread)),
                      if (showArchivedEntry)
                        SliverToBoxAdapter(child: _buildArchivedEntry(count: state.archivedCount, inArchive: inArchive)),
                      const SliverToBoxAdapter(child: SizedBox(height: Ct.s2)),
                      SliverPadding(
                        padding: const EdgeInsets.only(top: 4),
                        sliver: _chatListSliver(state, currentUserId, currentUserName, onlineUserIds.onlineUserIds),
                      ),
                      if (state.isLoadingMore)
                        const SliverToBoxAdapter(
                          child: Padding(padding: EdgeInsets.symmetric(vertical: 28), child: Center(child: CircularProgressIndicator(color: Ct.accent, strokeWidth: 3))),
                        ),
                      const SliverToBoxAdapter(child: SizedBox(height: 110)),
                    ],
                  ),
                ),
          if (state.isSelectionMode) _buildBulkActionsBar(),
        ]),
      ),
    );
  }

  // ✅ Recherche pilule sans bordure (= homepage)
  Widget _buildSearchBarGlass() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Ct.s5, 0, Ct.s5, Ct.s4),
      child: Container(
        height: 40,
        decoration: BoxDecoration(color: Ct.searchBg(context), borderRadius: BorderRadius.circular(Ct.rPill)),
        child: Semantics(
          label: _s(context, 'chatlist_search_label'),
          textField: true,
          child: TextField(
            controller: _searchCtrl,
            onChanged: _onSearchChanged,
            textInputAction: TextInputAction.search,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Ct.textMain(context)),
            decoration: InputDecoration(
              hintText: _s(context, 'chatlist_search_hint'),
              hintStyle: TextStyle(fontSize: 12.5, color: Ct.textSecondary(context)),
              prefixIcon: Icon(Icons.search_rounded, size: 18, color: Ct.textSecondary(context)),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.close_rounded, size: 17, color: Ct.textSecondary(context)),
                      tooltip: _s(context, 'common_clear'),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        _searchDebounce?.cancel();
                        _searchCtrl.clear();
                        setState(() {});
                        ref.read(chatListProvider.notifier).search('');
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEscalationBanner(int pending) {
    return Semantics(
      button: true,
      label: _s(context, 'chatlist_pending_escalations'),
      child: GestureDetector(
        onTap: () { HapticFeedback.selectionClick(); context.pushNamed('chatEscalationReceived'); },
        child: Container(
          margin: const EdgeInsets.fromLTRB(Ct.s5, 0, Ct.s5, Ct.s3),
          padding: const EdgeInsets.symmetric(horizontal: Ct.s4, vertical: Ct.s3),
          decoration: BoxDecoration(color: Ct.danger.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(Ct.rMd), border: Border.all(color: Ct.danger.withValues(alpha: 0.25))),
          child: Row(children: [
            const _PulseDot(color: Ct.danger, size: 10),
            const SizedBox(width: Ct.s3),
            Expanded(child: Text('$pending ${_s(context, 'chatlist_pending_escalations')}', style: ThixPolicy.bodyStyle.copyWith(color: Ct.danger, fontWeight: FontWeight.w900))),
            const Icon(Icons.arrow_forward_ios_rounded, color: Ct.danger, size: 12),
          ]),
        ),
      ),
    );
  }

  Widget _buildUnreadStrip(int total) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Ct.s5, Ct.s3, Ct.s5, 0),
      child: Row(children: [
        Container(width: 8, height: 8, decoration: const BoxDecoration(color: Ct.accent, shape: BoxShape.circle)),
        const SizedBox(width: Ct.s2),
        Expanded(child: Text('$total ${_s(context, 'chatlist_unread_label')}', style: ThixPolicy.captionStyle.copyWith(fontWeight: FontWeight.w900, color: Ct.textMain(context)))),
        GestureDetector(
          onTap: _markAllAsRead,
          child: Text(_s(context, 'chatlist_mark_all_read'), style: ThixPolicy.captionStyle.copyWith(fontWeight: FontWeight.w800, color: Ct.accent, decoration: TextDecoration.underline, decorationColor: Ct.accent)),
        ),
      ]),
    );
  }

  // ✅ Chips actives en DÉGRADÉ VERT (= mix tabs homepage)
  Widget _chip({required String label, required bool selected, required VoidCallback onTap, IconData? icon, Color? accent}) {
    final base = accent ?? Ct.accent;
    return Padding(
      padding: const EdgeInsets.only(right: Ct.s2),
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: () { HapticFeedback.selectionClick(); onTap(); },
          borderRadius: BorderRadius.circular(Ct.rPill),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 13),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: selected && accent == null ? Ct.brandGradient : null,
              color: selected ? (accent == null ? null : base) : Ct.card(context),
              borderRadius: BorderRadius.circular(Ct.rPill),
              border: Border.all(color: selected ? base : Ct.border(context), width: 1),
              boxShadow: selected ? Ct.shadow(base, a: 0.25, blur: 8, y: 2) : null,
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[Icon(icon, size: 12, color: selected ? Colors.white : base), const SizedBox(width: 5)],
              Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: selected ? Colors.white : Ct.textSecondary(context))),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _buildFilters(int selected, int totalUnread, int archivedCount) {
    final archivedLabel = archivedCount > 0 ? '${_s(context, 'chatlist_filter_archived')} ($archivedCount)' : _s(context, 'chatlist_filter_archived');
    final labels = [
      _s(context, 'chatlist_filter_all'),
      totalUnread > 0 ? '${_s(context, 'chatlist_filter_unread')} ($totalUnread)' : _s(context, 'chatlist_filter_unread'),
      _s(context, 'chatlist_filter_teams'),
      _s(context, 'chatlist_filter_personal'),
      _s(context, 'chatlist_filter_pinned'),
      archivedLabel,
    ];
    return SizedBox(
      height: 32,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: Ct.s5),
        scrollDirection: Axis.horizontal,
        children: [
          for (var i = 0; i < _filterCount; i++)
            _chip(
              label: labels[i],
              selected: selected == i && !_onlyEscalations,
              onTap: () {
                if (_onlyEscalations) setState(() => _onlyEscalations = false);
                ref.read(chatListProvider.notifier).setFilter(i);
              },
            ),
          _chip(
            label: _s(context, 'chatlist_filter_escalations', fb: 'Escalades'),
            icon: Icons.swap_vert_rounded,
            accent: Ct.danger,
            selected: _onlyEscalations,
            onTap: () => setState(() => _onlyEscalations = !_onlyEscalations),
          ),
        ],
      ),
    );
  }

  Widget _chatListSliver(dynamic state, String currentUserId, String currentUserName, Set<String> onlineUserIds) {
    List<ChatConversation> list = state.filtered;
    if (_onlyEscalations) list = list.where((c) => c.isEscalation).toList();

    if (list.isEmpty) {
      final searching = _searchCtrl.text.trim().isNotEmpty;
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 80),
          child: Column(children: [
            Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Ct.accent.withValues(alpha: 0.10), shape: BoxShape.circle), child: Icon(searching ? Icons.search_off_rounded : Icons.chat_bubble_outline_rounded, size: 36, color: Ct.accent)),
            const SizedBox(height: Ct.s4),
            Text(
              searching
                  ? _s(context, 'chatlist_no_results')
                  : (_onlyEscalations
                      ? _s(context, 'chatlist_no_escalation', fb: 'Aucune escalade')
                      : (state.filterIndex == ChatFilter.archived ? _s(context, 'chatlist_no_archived') : _s(context, 'chatlist_no_conversation'))),
              style: ThixPolicy.titleStyle.copyWith(color: Ct.textSecondary(context), fontSize: 13),
            ),
          ]),
        ),
      );
    }

    final bool selectionMode = state.isSelectionMode as bool;
    final Set selectedIds = state.selectedIds as Set;

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (ctx, idx) {
          final conv = list[idx];
          final last = conv.lastMessage;
          final t = last?.createdAt ?? conv.updatedAt;
          final unread = conv.unreadCount > 0;
          final isSelected = selectedIds.contains(conv.id);
          final otherUserId = conv.participantIds.firstWhere((id) => id != currentUserId, orElse: () => '');
          final isOnline = onlineUserIds.contains(otherUserId);

          String chatName = ChatListValidators.sanitize(conv.displayName, maxLength: _kMaxChatNameLength);
          final chatAvatar = ChatListValidators.sanitizeUrl(conv.displayAvatar);
          if (conv.isGroup) {
            if (chatName.isEmpty) chatName = _s(context, 'chatlist_group_thix');
          } else if (chatName.trim() == currentUserName.trim() || chatName.isEmpty) {
            final shortId = otherUserId.length > 4 ? otherUserId.substring(0, 4) : otherUserId;
            chatName = '${_s(context, 'chatlist_contact_thix')} (ID: $shortId)';
          }
          final escPending = _isEscalationPending(conv);

          // ✅ Tuile VERTE maison (remplace ConversationTile bleue)
          final tile = RepaintBoundary(
            child: _CtConvTile(
              conv: conv,
              chatName: chatName,
              chatAvatar: chatAvatar,
              isOnline: isOnline,
              unread: unread,
              isSelected: isSelected,
              timeText: _fmt(t),
              preview: _buildPreview(conv, currentUserId),
              onTap: () {
                if (selectionMode) {
                  ref.read(chatListProvider.notifier).toggleSelection(conv.id);
                } else {
                  _openConversation(conv);
                }
              },
              onLongPress: () {
                final n = ref.read(chatListProvider.notifier);
                if (!selectionMode) n.enterSelectionMode();
                n.toggleSelection(conv.id);
              },
              onContextMenu: () => _showContextMenu(conv),
            ),
          );

          final Widget tileWithBadge = conv.isEscalation
              ? Stack(children: [
                  tile,
                  Positioned(left: 54, top: 8, child: IgnorePointer(child: _EscalationBadge(pending: escPending))),
                ])
              : tile;

          return Dismissible(
            key: ValueKey('tile_${conv.id}'),
            direction: selectionMode ? DismissDirection.none : DismissDirection.horizontal,
            confirmDismiss: (dir) async {
              HapticFeedback.selectionClick();
              final notifier = ref.read(chatListProvider.notifier);
              if (dir == DismissDirection.endToStart) {
                final wasArchived = conv.isArchived;
                await _guard(() => notifier.toggleArchive(conv.id));
                _showUndo(wasArchived ? _s(context, 'chatlist_unarchived') : _s(context, 'chatlist_archived'), () => _guard(() => notifier.toggleArchive(conv.id)));
              } else if (unread) {
                await _guard(() => notifier.markAsRead(conv.id));
                _showInfo(_s(context, 'chatlist_marked_read'));
              } else {
                await _guard(() => notifier.markAsUnread(conv.id));
                _showInfo(_s(context, 'chatlist_marked_unread'));
              }
              return false;
            },
            background: Container(alignment: Alignment.centerLeft, padding: const EdgeInsets.only(left: Ct.s5), color: Ct.accent.withValues(alpha: 0.10), child: const Icon(Icons.done_all_rounded, color: Ct.accentDp)),
            secondaryBackground: Container(alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: Ct.s5), color: Ct.amber, child: const Icon(Icons.archive_outlined, color: Ct.warning)),
            child: tileWithBadge,
          );
        },
        childCount: list.length,
      ),
    );
  }

  String _fmt(DateTime d) {
    final localDate = d.toLocal();
    final now = DateTime.now();
    final day = DateTime(localDate.year, localDate.month, localDate.day);
    final today = DateTime(now.year, now.month, now.day);
    if (day == today) return DateFormat('HH:mm').format(localDate);
    if (day == today.subtract(const Duration(days: 1))) return _s(context, 'chatlist_yesterday');
    if (now.difference(localDate).inDays < 7) {
      try {
        return DateFormat('EEEE', Localizations.localeOf(context).languageCode).format(localDate);
      } catch (_) {
        return DateFormat('EEEE', 'fr_FR').format(localDate);
      }
    }
    return DateFormat('dd/MM/yy').format(localDate);
  }
}

// ════════════════════════════════════════════════════════════════════════════
// ✅ TUILE DE CONVERSATION VERTE (design homepage : compact, hairline, vert)
// ════════════════════════════════════════════════════════════════════════════
class _CtConvTile extends StatelessWidget {
  final ChatConversation conv;
  final String chatName;
  final String? chatAvatar;
  final bool isOnline;
  final bool unread;
  final bool isSelected;
  final String timeText;
  final ChatListPreview preview;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onContextMenu;

  const _CtConvTile({required this.conv, required this.chatName, required this.chatAvatar, required this.isOnline, required this.unread, required this.isSelected, required this.timeText, required this.preview, required this.onTap, required this.onLongPress, required this.onContextMenu});

  @override
  Widget build(BuildContext context) {
    final secondary = Ct.textSecondary(context);
    final previewColor = preview.color ?? (preview.strong || unread ? Ct.textMain(context) : secondary);
    return Material(
      color: isSelected ? Ct.accentPale.withValues(alpha: Ct.isDark(context) ? 0.12 : 0.55) : Ct.card(context),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: Ct.s4, vertical: 10),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Ct.border(context), width: 0.6))),
          child: Row(children: [
            // Avatar : anneau story si en ligne, sinon hairline
            Stack(clipBehavior: Clip.none, children: [
              Container(
                width: 52, height: 52,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(shape: BoxShape.circle, gradient: isOnline && !conv.isGroup ? Ct.storyRing : null, color: isOnline && !conv.isGroup ? null : Ct.border(context)),
                child: Container(
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Ct.card(context), width: 1.6)),
                  child: ClipOval(
                    child: chatAvatar != null
                        ? CachedNetworkImage(imageUrl: chatAvatar!, fit: BoxFit.cover, memCacheWidth: 140,
                            placeholder: (_, __) => Container(color: Ct.accentPale),
                            errorWidget: (_, __, ___) => _avatarFallback(context))
                        : _avatarFallback(context),
                  ),
                ),
              ),
              if (isSelected)
                Positioned(bottom: -2, right: -2, child: Container(width: 20, height: 20, decoration: BoxDecoration(gradient: Ct.brandGradient, shape: BoxShape.circle, border: Border.all(color: Ct.card(context), width: 2)), child: const Icon(Icons.check_rounded, size: 12, color: Colors.white)))
              else if (isOnline && !conv.isGroup)
                Positioned(bottom: 0, right: 0, child: Container(width: 13, height: 13, decoration: BoxDecoration(color: Ct.online, shape: BoxShape.circle, border: Border.all(color: Ct.card(context), width: 2)))),
            ]),
            const SizedBox(width: Ct.s3),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Row(children: [
                  Expanded(child: Text(chatName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, fontWeight: unread ? FontWeight.w900 : FontWeight.w700, color: Ct.textMain(context), letterSpacing: -0.2))),
                  if (conv.isCurrentlyMuted) ...[Icon(Icons.volume_off_rounded, size: 13, color: secondary), const SizedBox(width: 4)],
                  if (conv.isPinned) ...[const Icon(Icons.push_pin_rounded, size: 13, color: Ct.accent), const SizedBox(width: 4)],
                  if (conv.isLocked) ...[Icon(Icons.lock_rounded, size: 12, color: secondary), const SizedBox(width: 4)],
                  Text(timeText, style: TextStyle(fontSize: 10.5, fontWeight: unread ? FontWeight.w900 : FontWeight.w600, color: unread ? Ct.accentDp : secondary)),
                ]),
                const SizedBox(height: 3),
                Row(children: [
                  if (preview.icon != null) ...[Icon(preview.icon, size: 14, color: preview.color ?? secondary), const SizedBox(width: 4)],
                  if (preview.prefix != null) ...[Text('${preview.prefix} ', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Ct.accentDp))],
                  Expanded(child: Text(preview.text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, height: 1.25, fontWeight: preview.strong || unread ? FontWeight.w700 : FontWeight.w500, color: previewColor))),
                  const SizedBox(width: 6),
                  if (unread)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(gradient: Ct.brandGradient, borderRadius: BorderRadius.circular(Ct.rPill), boxShadow: Ct.shadow(Ct.accent, a: 0.30, blur: 6, y: 2)),
                      child: Text(conv.unreadCount > 99 ? '99+' : '${conv.unreadCount}', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
                    )
                  else if (conv.isArchived)
                    Icon(Icons.archive_outlined, size: 14, color: secondary),
                  GestureDetector(
                    onTap: onContextMenu,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(padding: const EdgeInsets.only(left: 6), child: Icon(Icons.more_horiz_rounded, size: 18, color: secondary)),
                  ),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _avatarFallback(BuildContext context) {
    if (conv.isGroup) {
      return Container(color: Ct.accentPale, child: const Icon(Icons.group_rounded, size: 24, color: Ct.accentDp));
    }
    return Container(
      color: Ct.accentPale,
      child: Center(child: Text(ChatListValidators.safeInitial(chatName), style: const TextStyle(color: Ct.accentDp, fontWeight: FontWeight.w900, fontSize: 17))),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// ✅ NAV BOTTOM VERTE (= _buildBottomNav homepage : FAB 52 gradient, trait vert)
// ════════════════════════════════════════════════════════════════════════════
class _CtBottomNav extends StatelessWidget {
  final int selected;
  final int networkBadge;
  final int chatBadge;
  final int callsBadge;
  final void Function(int) onTap;
  final VoidCallback onCreate;
  final VoidCallback onDoubleTapChats;

  const _CtBottomNav({required this.selected, required this.networkBadge, required this.chatBadge, required this.callsBadge, required this.onTap, required this.onCreate, required this.onDoubleTapChats});

  @override
  Widget build(BuildContext context) {
    final isDark = Ct.isDark(context);
    return Container(
      decoration: BoxDecoration(color: isDark ? Ct.inkSoft : Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(24)), boxShadow: Ct.shadow(Ct.ink, a: isDark ? 0.5 : 0.12, blur: 22, y: -4)),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(children: [
            _CtNavTab(icon: selected == 0 ? Icons.people_alt_rounded : Icons.people_alt_outlined, label: 'Réseau', active: selected == 0, badge: networkBadge, onTap: () => onTap(0)),
            _CtNavTab(icon: selected == 1 ? Icons.chat_bubble_rounded : Icons.chat_bubble_outline_rounded, label: 'Discussions', active: selected == 1, badge: chatBadge, onTap: () => onTap(1), onDoubleTap: onDoubleTapChats),
            SizedBox(width: 66, child: Center(child: Transform.translate(offset: const Offset(0, -14), child: GestureDetector(
              onTap: () { HapticFeedback.mediumImpact(); onCreate(); },
              child: Container(width: 52, height: 52, decoration: BoxDecoration(gradient: Ct.brandGradient, shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 2), boxShadow: Ct.shadow(Ct.accentDp, a: 0.45, blur: 16, y: 6)), child: const Icon(Icons.add_rounded, color: Colors.white, size: 25)),
            )))),
            _CtNavTab(icon: selected == 2 ? Icons.call_rounded : Icons.call_outlined, label: 'Appels', active: selected == 2, badge: callsBadge, onTap: () => onTap(2)),
            _CtNavTab(icon: selected == 3 ? Icons.settings_rounded : Icons.settings_outlined, label: 'Réglages', active: selected == 3, onTap: () => onTap(3)),
          ]),
        ),
      ),
    );
  }
}

class _CtNavTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final int badge;
  final VoidCallback onTap;
  final VoidCallback? onDoubleTap;
  const _CtNavTab({required this.icon, required this.label, required this.active, required this.onTap, this.badge = 0, this.onDoubleTap});
  @override
  Widget build(BuildContext context) {
    final isDark = Ct.isDark(context);
    final color = active ? Ct.accent : (isDark ? Colors.white70 : Ct.ink.withValues(alpha: 0.72));
    return Expanded(
      child: GestureDetector(
        onTap: () { HapticFeedback.selectionClick(); onTap(); },
        onDoubleTap: onDoubleTap,
        behavior: HitTestBehavior.opaque,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Stack(clipBehavior: Clip.none, children: [
            Icon(icon, size: 21, color: color),
            if (badge > 0)
              Positioned(top: -4, right: -8, child: Container(padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1), decoration: BoxDecoration(color: Ct.danger, borderRadius: BorderRadius.circular(8), border: Border.all(color: isDark ? Ct.inkSoft : Colors.white, width: 1.2)), child: Text(badge > 9 ? '9+' : '$badge', style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w900)))),
          ]),
          const SizedBox(height: 2),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9.5, fontWeight: active ? FontWeight.w900 : FontWeight.w600, color: color)),
          Container(margin: const EdgeInsets.only(top: 3), width: active ? 18 : 0, height: 3, decoration: BoxDecoration(color: Ct.accent, borderRadius: BorderRadius.circular(2))),
        ]),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// BADGE ESCALADE (rouge live homepage)
// ════════════════════════════════════════════════════════════════════════════
class _EscalationBadge extends StatelessWidget {
  final bool pending;
  const _EscalationBadge({required this.pending});
  @override
  Widget build(BuildContext context) {
    final color = pending ? Ct.danger : Ct.warning;
    return Container(
      width: 20, height: 20,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: Ct.card(context), width: 2), boxShadow: Ct.shadow(color, a: 0.35, blur: 6, y: 2)),
      child: const Icon(Icons.swap_vert_rounded, size: 12, color: Colors.white),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// BOUTON D'APP BAR (= _HeaderBtn homepage : cercle 38 #F1F4F9)
// ════════════════════════════════════════════════════════════════════════════
class _AppBarBtn extends StatelessWidget {
  final IconData icon;
  final String semanticsLabel;
  final VoidCallback onTap;
  final bool badge;
  const _AppBarBtn({required this.icon, required this.semanticsLabel, required this.onTap, this.badge = false});
  @override
  Widget build(BuildContext context) {
    final isDark = Ct.isDark(context);
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: GestureDetector(
        onTap: () { HapticFeedback.selectionClick(); onTap(); },
        child: Container(
          width: 38, height: 38,
          decoration: BoxDecoration(color: Ct.searchBg(context), shape: BoxShape.circle),
          child: Stack(alignment: Alignment.center, children: [
            Icon(icon, size: 19, color: isDark ? Colors.white : Ct.ink),
            if (badge)
              Positioned(top: 8, right: 9, child: Container(width: 7, height: 7, decoration: BoxDecoration(color: Ct.danger, shape: BoxShape.circle, border: Border.all(color: isDark ? Ct.inkSoft : Colors.white, width: 1.2)))),
          ]),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// CARTE DEMANDE DE CONNEXION (verte, gradient Accepter)
// ════════════════════════════════════════════════════════════════════════════
class _ConnectionRequestCard extends StatelessWidget {
  final ConnectionRequest request;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  const _ConnectionRequestCard({required this.request, required this.onAccept, required this.onDecline});

  @override
  Widget build(BuildContext context) {
    final sender = request.sender;
    final name = ChatListValidators.sanitize(sender?.displayName ?? '', maxLength: 18);
    final avatar = ChatListValidators.sanitizeUrl(sender?.avatarUrl);
    return Container(
      width: 180,
      padding: const EdgeInsets.all(Ct.s3),
      decoration: BoxDecoration(color: Ct.card(context), borderRadius: BorderRadius.circular(Ct.rLg), border: Border.all(color: Ct.border(context)), boxShadow: Ct.shadow(Ct.ink, a: 0.05, blur: 10, y: 3)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(1.6),
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: Ct.storyRing),
            child: CircleAvatar(
              radius: 15, backgroundColor: Ct.accentPale,
              backgroundImage: avatar != null ? CachedNetworkImageProvider(avatar) : null,
              child: avatar == null ? Text(ChatListValidators.safeInitial(name), style: const TextStyle(color: Ct.accentDp, fontWeight: FontWeight.w900, fontSize: 12)) : null,
            ),
          ),
          const SizedBox(width: Ct.s2),
          Expanded(child: Text(name.isEmpty ? '—' : name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ThixPolicy.titleStyle.copyWith(fontSize: 12, fontWeight: FontWeight.w900, color: Ct.textMain(context)))),
        ]),
        const Spacer(),
        Row(children: [
          Expanded(
            child: GestureDetector(
              onTap: onDecline,
              child: Container(
                height: 28, alignment: Alignment.center,
                decoration: BoxDecoration(color: Ct.searchBg(context), borderRadius: BorderRadius.circular(Ct.rPill)),
                child: Text('Refuser', style: TextStyle(fontWeight: FontWeight.w800, color: Ct.textSecondary(context), fontSize: 10)),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: GestureDetector(
              onTap: onAccept,
              child: Container(
                height: 28, alignment: Alignment.center,
                decoration: BoxDecoration(gradient: Ct.brandGradient, borderRadius: BorderRadius.circular(Ct.rPill), boxShadow: Ct.shadow(Ct.accent, a: 0.30, blur: 8, y: 2)),
                child: const Text('Accepter', style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 10)),
              ),
            ),
          ),
        ]),
      ]),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// POINT PULSANT (inchangé)
// ════════════════════════════════════════════════════════════════════════════
class _PulseDot extends StatefulWidget {
  final Color color;
  final double size;
  const _PulseDot({required this.color, required this.size});
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final scale = 1 + 0.25 * math.sin(_c.value * 2 * math.pi);
        return Container(
          width: widget.size * scale,
          height: widget.size * scale,
          decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle, boxShadow: [BoxShadow(color: widget.color.withValues(alpha: 0.4), blurRadius: 6)]),
        );
      },
      child: const SizedBox.shrink(),
    );
  }
}
