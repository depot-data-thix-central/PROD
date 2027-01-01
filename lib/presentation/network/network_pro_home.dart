// lib/presentation/network/network_pro_home.dart
// ─────────────────────────────────────────────────────────────────────────────
// THIX HUB — Home sociale : blanc, verre dépoli, texte noir / gris.
// Haut de page allégé, Radar compact, navigation avec libellés.
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:thix_id/core/theme/thix_design_policy.dart';
import 'package:thix_id/models/network_story.dart';
import 'package:thix_id/models/network_post.dart';
import 'package:thix_id/models/network_connection.dart';
import 'package:thix_id/features/network/data/network_service_provider.dart';
import 'package:thix_id/features/network/presentation/providers/feed_provider.dart';
import 'package:thix_id/features/network/presentation/providers/user_profile_providers.dart';
import 'package:thix_id/features/network/presentation/providers/hub_mix_providers.dart';
import 'package:thix_id/features/auth/presentation/providers/auth_controller.dart';
import 'package:thix_id/presentation/chat/providers/presence_provider.dart';
import 'package:thix_id/presentation/chat/providers/chat_list_provider.dart';
import 'package:thix_id/presentation/discovery/discovery_sections/discovery_section.dart';
import 'package:thix_id/presentation/discovery/discovery_providers/discovery_providers.dart';
import 'package:thix_id/presentation/discovery/discovery_pages/discovery_page.dart';
import 'package:thix_id/l10n/app_localizations.dart';
import 'ent_kit.dart';
import 'widgets/create_post_dialog.dart';
import 'widgets/create_story_dialog.dart';
import 'widgets/post_card.dart';
import 'widgets/story_viewer.dart';
import 'widgets/audio_spaces_strip.dart';
import 'widgets/mix/smart_mix_sliver.dart';
import 'widgets/mix/language_sheet.dart';
import 'widgets/mix/unified_search_sheet.dart';
import 'widgets/mix/mix_quick_sheet.dart' show showSavedItemsSheet, showAvailabilitySheet;
import 'widgets/mix/mix_cards.dart' show mixAvailability;
import 'package:thix_id/presentation/network/live/create_audio_space_sheet.dart';

export 'ent_kit.dart';

String _t(AppLocalizations l10n, String key, String fb, {List<String>? args}) {
  final v = l10n.t(key, args: args);
  return (v.isEmpty || v == key) ? fb : v;
}

// ════════════════════════════════════════════════════════════════════════════
// PALETTE NEUTRE
// ════════════════════════════════════════════════════════════════════════════
class _Ui {
  static const Color live = Color(0xFFE5484D);
  static const Color emerald = Color(0xFF059669);
  static const Color emeraldSoft = Color(0xFF10B981);
  static const Color emeraldPale = Color(0xFFECFDF5);
  static bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color bg(BuildContext c) => dark(c) ? const Color(0xFF000000) : Colors.white;
  static Color soft(BuildContext c) => dark(c) ? const Color(0xFF1C1C1E) : const Color(0xFFF4F4F5);
  static Color text(BuildContext c) => dark(c) ? Colors.white : const Color(0xFF111111);
  static Color grey(BuildContext c) => dark(c) ? const Color(0xFFA1A1AA) : const Color(0xFF6B6B70);
  static Color line(BuildContext c) => dark(c) ? const Color(0xFF2C2C2E) : const Color(0xFFE8E8EA);
}

// ════════════════════════════════════════════════════════════════════════════
// CATALOGUE APPS
// ════════════════════════════════════════════════════════════════════════════
class _ThixApp {
  final IconData icon;
  final String label;
  final String route;
  const _ThixApp(this.icon, this.label, this.route);
}

const List<_ThixApp> _kThixApps = [
  _ThixApp(Icons.people_alt_rounded, 'THIX Pro', '/network'),
  _ThixApp(Icons.explore_rounded, 'Découvrir', '/discover'),
  _ThixApp(Icons.chat_bubble_rounded, 'THIX Chat', '/chat'),
  _ThixApp(Icons.play_circle_rounded, 'Thidia', '/thix-media'),
  _ThixApp(Icons.emergency_rounded, 'THIX SOS', '/thix-sos'),
  _ThixApp(Icons.storefront_rounded, 'Market', '/market'),
  _ThixApp(Icons.event_rounded, 'Events', '/thix-event'),
  _ThixApp(Icons.memory_rounded, 'SONA SI', '/thix-ia'),
  _ThixApp(Icons.school_rounded, 'Learning', '/education'),
  _ThixApp(Icons.newspaper_rounded, 'News', '/thix-info'),
  _ThixApp(Icons.work_outline_rounded, 'Opps', '/opportunities'),
  _ThixApp(Icons.calendar_month_rounded, 'Booking', '/reservation'),
  _ThixApp(Icons.flag_rounded, 'Country', '/mon-pays'),
  _ThixApp(Icons.account_balance_wallet_rounded, 'Wallet', '/thix-money'),
  _ThixApp(Icons.favorite_rounded, 'Health', '/thix-sante'),
  _ThixApp(Icons.folder_rounded, 'THIX Doc', '/vault'),
  _ThixApp(Icons.qr_code_scanner_rounded, 'Scan QR', '/scanner_activation'),
  _ThixApp(Icons.ring_volume_rounded, 'THIX WED', '/thix-weeding'),
  _ThixApp(Icons.verified_rounded, 'Certification', '/certification'),
];

// ════════════════════════════════════════════════════════════════════════════
// PROVIDERS
// ════════════════════════════════════════════════════════════════════════════
final _storiesProvider = StateProvider<List<NetworkStory>>((ref) => []);
final _loadingStoriesProvider = StateProvider<bool>((ref) => true);
final _feedTypeProvider = StateProvider<String>((ref) => 'foryou');
final _suggestionsProvider = StateProvider<List<dynamic>>((ref) => []);
final _navVisibleProvider = StateProvider<bool>((ref) => true);
final _focusModeProvider = StateProvider<bool>((ref) => false);
final _notificationsUnreadProvider = StateProvider<int>((ref) => 0);

final activeLiveSessionsProvider = StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) async* {
  try {
    await for (final rows in Supabase.instance.client.from('live_sessions').stream(primaryKey: ['id']).eq('status', 'live').limit(10)) {
      yield rows;
    }
  } catch (e) {
    debugPrint('[LiveSessions] stream unavailable: $e');
    yield const <Map<String, dynamic>>[];
  }
});

// ════════════════════════════════════════════════════════════════════════════
// COMPOSANTS PUBLICS
// ════════════════════════════════════════════════════════════════════════════
class EntGlass extends StatelessWidget {
  final Widget child;
  final double radius;
  final double alpha;
  final double blur;
  final EdgeInsetsGeometry? padding;
  final Color? tint;
  const EntGlass({super.key, required this.child, this.radius = Ent.rLg, this.alpha = 0.78, this.blur = 20, this.padding, this.tint});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: (tint ?? _Ui.bg(context)).withValues(alpha: alpha),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: _Ui.line(context)),
          ),
          child: Material(type: MaterialType.transparency, child: child),
        ),
      ),
    );
  }
}

class EntAvatar extends StatelessWidget {
  final double size;
  final String? imageUrl;
  final bool isLive;
  final bool showRing;
  final bool ringSeen;
  const EntAvatar({super.key, required this.size, this.imageUrl, this.isLive = false, this.showRing = false, this.ringSeen = false});

  @override
  Widget build(BuildContext context) {
    final ring = isLive ? _Ui.live : (showRing && !ringSeen ? _Ui.text(context) : _Ui.line(context));
    final fallback = Container(color: _Ui.soft(context), child: Icon(Icons.person_rounded, size: size * 0.5, color: _Ui.grey(context)));
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: ring, width: isLive || showRing ? 2 : 1)),
      child: ClipOval(
        child: (imageUrl != null && imageUrl!.isNotEmpty)
            ? CachedNetworkImage(imageUrl: imageUrl!, fit: BoxFit.cover, placeholder: (_, __) => fallback, errorWidget: (_, __, ___) => fallback)
            : fallback,
      ),
    );
  }
}

class EntStoryCard extends StatelessWidget {
  final bool isMe;
  final bool hasStory;
  final bool isLive;
  final String name;
  final String? coverUrl;
  final String? avatarUrl;
  final VoidCallback onTap;
  final VoidCallback? onAdd;
  const EntStoryCard({super.key, required this.isMe, required this.hasStory, this.isLive = false, required this.name, this.coverUrl, this.avatarUrl, required this.onTap, this.onAdd});

  @override
  Widget build(BuildContext context) {
    final bg = (coverUrl != null && coverUrl!.isNotEmpty) ? coverUrl! : (avatarUrl ?? '');
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Ent.rMd),
        child: SizedBox(
          width: 104,
          child: Stack(fit: StackFit.expand, children: [
            if (bg.isNotEmpty) CachedNetworkImage(imageUrl: bg, fit: BoxFit.cover, errorWidget: (_, __, ___) => Container(color: _Ui.soft(context))) else Container(color: _Ui.soft(context)),
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87]))),
            Positioned(top: 8, left: 8, child: EntAvatar(size: 32, imageUrl: avatarUrl, isLive: isLive, showRing: !isMe)),
            if (isMe)
              Positioned(
                top: 26,
                left: 26,
                child: GestureDetector(
                  onTap: onAdd,
                  child: Container(width: 20, height: 20, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black, border: Border.all(color: Colors.white, width: 1.5)), child: const Icon(Icons.add_rounded, size: 12, color: Colors.white)),
                ),
              ),
            Positioned(bottom: 8, left: 8, right: 8, child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ThixPolicy.captionStyle.copyWith(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11.5))),
          ]),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// PAGE PRINCIPALE
// ════════════════════════════════════════════════════════════════════════════
class NetworkProHome extends ConsumerStatefulWidget {
  const NetworkProHome({super.key});
  @override
  ConsumerState<NetworkProHome> createState() => _NetworkProHomeState();
}

class _NetworkProHomeState extends ConsumerState<NetworkProHome> with AutomaticKeepAliveClientMixin {
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<bool> _showTop = ValueNotifier<bool>(false);
  final Set<String> _dismissed = <String>{};
  DateTime? _lastRefreshTime;
  static const _refreshCooldown = Duration(seconds: 60);
  bool _isLoadingMore = false;
  bool _scanning = false;
  Timer? _scrollDebounce;
  Timer? _suggestionTimer;
  Timer? _navStopTimer;
  int _suggestionRefreshCount = 0;
  static const int _maxSuggestions = 100;
  static const int _maxSuggestionRefreshes = 10;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _showTop.dispose();
    _scrollDebounce?.cancel();
    _suggestionTimer?.cancel();
    _navStopTimer?.cancel();
    super.dispose();
  }

  // ✅ Masquage intelligent : scroll bas → barres montent ; scroll haut ou arrêt → réapparaissent.
  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final bars = ref.read(_navVisibleProvider.notifier);
    if (pos.pixels <= 80 || pos.userScrollDirection == ScrollDirection.forward) {
      bars.state = true;
    } else if (pos.userScrollDirection == ScrollDirection.reverse) {
      bars.state = false;
    }
    _showTop.value = pos.pixels > 900;

    // Réapparition après arrêt du scroll (280ms)
    _navStopTimer?.cancel();
    _navStopTimer = Timer(const Duration(milliseconds: 280), () {
      if (mounted && !bars.state) bars.state = true;
    });

    _scrollDebounce?.cancel();
    _scrollDebounce = Timer(const Duration(milliseconds: 150), () {
      if (!mounted || !_scrollController.hasClients) return;
      if (pos.pixels >= pos.maxScrollExtent - 700 && !_isLoadingMore) {
        final notifier = ref.read(feedProvider.notifier);
        if (!ref.read(feedProvider).isLoading && notifier.hasMore) {
          _isLoadingMore = true;
          notifier.loadMore().whenComplete(() {
            if (mounted) _isLoadingMore = false;
          });
        }
      }
    });
  }

  void _scrollToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(0, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
  }

  void _onHomeTap() {
    if (_scrollController.hasClients && _scrollController.offset > 40) {
      _scrollToTop();
    } else {
      _onRefresh();
    }
  }

  // ─── Données ───
  Future<void> _init() async {
    final now = DateTime.now();
    final needsRefresh = _lastRefreshTime == null || now.difference(_lastRefreshTime!) > _refreshCooldown;
    await ref.read(feedProvider.notifier).loadFeed(feedType: ref.read(_feedTypeProvider), force: needsRefresh);
    if (!mounted) return;
    if (needsRefresh) _lastRefreshTime = now;
    await Future.wait([_loadStories(), _loadSuggestions(), _loadNotificationBadge()]);
  }

  // ✅ Compteur réel de notifications non lues
  Future<void> _loadNotificationBadge() async {
    try {
      final uid = Supabase.instance.client.auth.currentUser?.id;
      if (uid == null) return;
      final rows = await Supabase.instance.client
          .from('notifications')
          .select('id')
          .eq('user_id', uid)
          .eq('is_read', false)
          .limit(99);
      if (mounted) ref.read(_notificationsUnreadProvider.notifier).state = (rows as List).length;
    } catch (e) {
      debugPrint('[Notifications] badge error: $e');
    }
  }

  Future<void> _loadStories() async {
    try {
      final data = await ref.read(networkServiceProvider).getActiveStories();
      if (!mounted) return;
      ref.read(_storiesProvider.notifier).state = data;
    } catch (e) {
      debugPrint('[Stories] Load error: $e');
    }
    if (mounted) ref.read(_loadingStoriesProvider.notifier).state = false;
  }

  Future<void> _loadSuggestions() async {
    try {
      final data = await ref.read(networkServiceProvider).getSuggestedConnections(limit: 30);
      if (!mounted) return;
      final byId = <String, dynamic>{};
      for (final s in [...ref.read(_suggestionsProvider), ...data]) {
        byId['${s.id}'] = s;
      }
      ref.read(_suggestionsProvider.notifier).state = byId.values.take(_maxSuggestions).toList();
      _shuffleSuggestions();
      _suggestionTimer?.cancel();
      if (_suggestionRefreshCount < _maxSuggestionRefreshes) {
        _suggestionTimer = Timer.periodic(const Duration(minutes: 1), (_) {
          _suggestionRefreshCount++;
          if (_suggestionRefreshCount >= _maxSuggestionRefreshes) {
            _suggestionTimer?.cancel();
          } else {
            _shuffleSuggestions();
          }
        });
      }
    } catch (e) {
      debugPrint('[Suggestions] Load error: $e');
    }
  }

  void _shuffleSuggestions() {
    if (!mounted) return;
    final suggestions = ref.read(_suggestionsProvider);
    if (suggestions.isEmpty) return;
    final list = List<dynamic>.from(suggestions)..shuffle(Random());
    ref.read(_suggestionsProvider.notifier).state = list.take(10).toList();
  }

  Future<void> _scanRadar() async {
    if (_scanning) return;
    HapticFeedback.mediumImpact();
    setState(() => _scanning = true);
    ref.read(_suggestionsProvider.notifier).state = [];
    await _loadSuggestions();
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) setState(() => _scanning = false);
  }

  Future<void> _connect(dynamic u) async {
    final id = '${u.id}';
    final name = '${u.name}'.split(' ').first;
    HapticFeedback.selectionClick();
    ref.read(_suggestionsProvider.notifier).state = ref.read(_suggestionsProvider).where((s) => '${s.id}' != id).toList();
    try {
      await ref.read(networkServiceProvider).sendConnectionRequest(id);
      if (mounted) _toast('Demande envoyée à $name');
    } catch (e) {
      debugPrint('[Radar] connect error: $e');
      if (mounted) _toast('Connexion impossible. Réessayez.', error: true);
    }
  }

  Future<void> _onRefresh() async {
    HapticFeedback.mediumImpact();
    await ref.read(feedProvider.notifier).loadFeed(feedType: ref.read(_feedTypeProvider), force: true);
    if (!mounted) return;
    _lastRefreshTime = DateTime.now();
    await Future.wait([_loadStories(), _loadSuggestions(), _loadNotificationBadge()]);
    if (!mounted) return;
    ref.invalidate(activeLiveSessionsProvider);
    ref.invalidate(hubMixSourcesProvider);
    ref.invalidate(weatherProvider);
    ref.invalidate(discoveryFeedQueueProvider);
    ref.invalidate(discoverySectionProvider);
  }

  void _selectFeed(String key) {
    if (ref.read(_feedTypeProvider) == key) {
      _scrollToTop();
      return;
    }
    HapticFeedback.selectionClick();
    ref.read(_feedTypeProvider.notifier).state = key;
    ref.read(feedProvider.notifier).loadFeed(feedType: key, force: true);
    _lastRefreshTime = DateTime.now();
    _scrollToTop();
  }

  // ─── Actions ───
  void _toast(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: error ? _Ui.live : const Color(0xFF111111),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Ent.rPill)),
      content: Text(message, style: const TextStyle(color: Colors.white)),
    ));
  }

  Future<void> _openCreateStory() async {
    final ok = await CreateStoryDialog.show(context);
    if (ok == true && mounted) await _loadStories();
  }

  void _openCreatePost() {
    HapticFeedback.selectionClick();
    CreatePostDialog.show(context);
  }

  void _openCreateAudioSpace() {
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => const CreateAudioSpaceSheet());
  }

  void _openStories(List<NetworkStory> stories) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => StoryViewer(stories: stories, initialIndex: 0)));
  }

  void _openDiscover() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DiscoveryPage()));
  }

  void _safePush(String path) {
    if (!mounted) return;
    try {
      context.push(path);
    } catch (e) {
      debugPrint('[Nav] Push error: $e');
    }
  }

  void _openApp(_ThixApp app) {
    HapticFeedback.selectionClick();
    if (app.route == '/network') {
      _scrollToTop();
    } else if (app.route == '/discover') {
      _openDiscover();
    } else if (app.route == '/chat') {
      context.go('/chat');
    } else {
      _safePush(app.route);
    }
  }

  Future<void> _openComments(String postId) async => _safePush('/network/comments/$postId');

  Future<void> _invite(String userId) async {
    await Clipboard.setData(ClipboardData(text: 'https://thix.id/network/profile/$userId'));
    if (mounted) _toast('Lien de votre profil copié');
  }

  // ─── Feuilles ───
  Widget _sheet(BuildContext ctx, String title, Widget body) {
    return EntGlass(
      radius: 24,
      alpha: 0.94,
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.75),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(color: _Ui.line(ctx), borderRadius: BorderRadius.circular(4)))),
              const SizedBox(height: 12),
              Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _Ui.text(ctx))),
              const SizedBox(height: 8),
              body,
            ]),
          ),
        ),
      ),
    );
  }

  Widget _tile(BuildContext ctx, IconData icon, String label, VoidCallback onTap, {bool selected = false}) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: _Ui.text(ctx), size: 21),
      title: Text(label, style: TextStyle(fontSize: 14, fontWeight: selected ? FontWeight.w800 : FontWeight.w500, color: _Ui.text(ctx))),
      trailing: selected ? Icon(Icons.check_rounded, color: _Ui.text(ctx), size: 20) : null,
      onTap: () {
        Navigator.pop(ctx);
        onTap();
      },
    );
  }

  void _openAppsSheet(AppLocalizations l10n, String userId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _sheet(
        ctx,
        _t(l10n, 'thix_apps_title', 'Tous les services'),
        Column(mainAxisSize: MainAxisSize.min, children: [
          GridView.builder(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 0.85),
            itemCount: _kThixApps.length,
            itemBuilder: (c, i) {
              final app = _kThixApps[i];
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  Navigator.pop(ctx);
                  _openApp(app);
                },
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Container(width: 48, height: 48, decoration: BoxDecoration(color: _Ui.soft(ctx), shape: BoxShape.circle), child: Icon(app.icon, size: 21, color: app.route == '/thix-sos' ? _Ui.live : _Ui.text(ctx))),
                  const SizedBox(height: 5),
                  Text(app.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: _Ui.text(ctx))),
                ]),
              );
            },
          ),
          _tile(ctx, Icons.person_add_alt_rounded, 'Inviter : copier mon lien', () => _invite(userId)),
        ]),
      ),
    );
  }

  void _openQuickCreate() {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _sheet(
        ctx,
        'Créer',
        Column(mainAxisSize: MainAxisSize.min, children: [
          _tile(ctx, Icons.edit_square, 'Publication', _openCreatePost),
          _tile(ctx, Icons.auto_stories_rounded, 'Story', _openCreateStory),
          _tile(ctx, Icons.mic_rounded, 'Space audio', _openCreateAudioSpace),
          _tile(ctx, Icons.group_add_rounded, 'Groupe', () => _safePush('/chat/group/create')),
        ]),
      ),
    );
  }

  void _openFilters(AppLocalizations l10n) {
    final current = ref.read(mixFilterProvider);
    final focus = ref.read(_focusModeProvider);
    final savedCount = ref.read(savedItemsProvider).valueOrNull?.length ?? 0;
    final tabs = <String, (IconData, String)>{
      'all': (Icons.auto_awesome_rounded, _t(l10n, 'mix_all', 'Tout')),
      'news': (Icons.newspaper_rounded, _t(l10n, 'mix_news', 'Actualités')),
      'market': (Icons.storefront_rounded, _t(l10n, 'mix_market', 'Market')),
      'opps': (Icons.work_outline_rounded, _t(l10n, 'mix_opps', 'Opportunités')),
      'learning': (Icons.school_rounded, _t(l10n, 'mix_learning', 'Formations')),
      'videos': (Icons.play_circle_rounded, _t(l10n, 'mix_videos', 'Vidéos')),
    };
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _sheet(
        ctx,
        'Personnaliser le fil',
        Column(mainAxisSize: MainAxisSize.min, children: [
          for (final e in tabs.entries) _tile(ctx, e.value.$1, e.value.$2, () => ref.read(mixFilterProvider.notifier).state = e.key, selected: current == e.key),
          Divider(color: _Ui.line(ctx)),
          _tile(ctx, Icons.chrome_reader_mode_outlined, 'Mode lecture', () => ref.read(_focusModeProvider.notifier).state = !focus, selected: focus),
          _tile(ctx, Icons.bookmark_border_rounded, 'Enregistrés ($savedCount)', () => showSavedItemsSheet(context)),
          _tile(ctx, Icons.explore_outlined, _t(l10n, 'thix_discover', 'Découvrir'), _openDiscover),
        ]),
      ),
    );
  }

  void _showShareSheet(AppLocalizations l10n, dynamic post) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _sheet(
        ctx,
        'Partager',
        _tile(ctx, Icons.link_rounded, _t(l10n, 'network_copy_link', 'Copier le lien'), () async {
          await Clipboard.setData(ClipboardData(text: 'https://thix.id/network/post/${post.id}'));
          if (!mounted) return;
          _toast(_t(l10n, 'network_link_copied', 'Lien copié'));
          try {
            await ref.read(networkServiceProvider).sharePost('${post.id}');
          } catch (e) {
            debugPrint('[Share] Error: $e');
          }
        }),
      ),
    );
  }

  // ─── Build ───
  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final currentUser = ref.watch(authControllerProvider).valueOrNull;
    if (currentUser == null) {
      return Scaffold(backgroundColor: _Ui.bg(context), body: Center(child: CircularProgressIndicator(strokeWidth: 2.5, color: _Ui.text(context))));
    }
    final feedAsync = ref.watch(feedProvider);
    final liveSessions = ref.watch(activeLiveSessionsProvider).valueOrNull ?? const <Map<String, dynamic>>[];
    final liveHostIds = liveSessions.map((s) => s['host_id']?.toString() ?? '').where((id) => id.isNotEmpty).toSet();
    final onlineIds = ref.watch(presenceProvider).onlineUserIds;
    final unreadChats = ref.watch(chatListProvider).totalUnread;
    final unreadNotifs = ref.watch(_notificationsUnreadProvider);
    final barsVisible = ref.watch(_navVisibleProvider);
    final focus = ref.watch(_focusModeProvider);
    ref.watch(savedItemsProvider);
    final suggestions = ref.watch(_suggestionsProvider).where((s) => !_dismissed.contains('${s.id}')).toList();
    final safeTop = MediaQuery.of(context).padding.top;
    final safeBottom = MediaQuery.of(context).padding.bottom;
    final topPad = safeTop + 98;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/');
      },
      child: Scaffold(
        backgroundColor: _Ui.bg(context),
        body: Stack(children: [
          RefreshIndicator(
            color: _Ui.text(context),
            backgroundColor: _Ui.bg(context),
            edgeOffset: topPad,
            onRefresh: _onRefresh,
            child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              slivers: [
                SliverToBoxAdapter(child: SizedBox(height: topPad)),
                if (!focus) ...[
                  SliverToBoxAdapter(child: _buildStories(l10n, currentUser.id, currentUser.photoUrl, liveHostIds, onlineIds)),
                  SliverToBoxAdapter(child: _buildComposer(l10n, currentUser.photoUrl, currentUser.id)),
                  SliverToBoxAdapter(child: _buildHubStrip(liveSessions.length, focus)),
                  const SliverToBoxAdapter(child: AudioSpacesStrip()),
                  SliverToBoxAdapter(child: _buildRadar(l10n, suggestions, liveHostIds)),
                ],
                SliverToBoxAdapter(child: Container(height: 6, color: _Ui.soft(context))),
                feedAsync.when(
                  loading: () => SliverToBoxAdapter(child: _buildSkeleton()),
                  error: (e, _) {
                    debugPrint('[Feed] $e');
                    return SliverToBoxAdapter(child: _buildMessage('Impossible de charger le fil.'));
                  },
                  data: (posts) => SmartMixSliver(
                    posts: posts,
                    suggestions: focus ? <NetworkConnection>[] : suggestions.whereType<NetworkConnection>().toList(),
                    currentUserId: currentUser.id,
                    onConnect: _connect,
                    discoveryBuilder: (c, i) => focus ? const SizedBox.shrink() : DiscoveryFeedSlot(index: i ~/ 3),
                    emptyState: _buildMessage(_t(l10n, 'network_empty_feed', 'Rien à afficher pour le moment')),
                    postBuilder: (c, post, isFirst) => ColoredBox(
                      color: _Ui.bg(c),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        if (!isFirst) Container(height: 6, color: _Ui.soft(c)),
                        _AuthorPostPager(
                          key: ValueKey(post.id),
                          post: post,
                          currentProfileId: currentUser.id,
                          isFirst: isFirst,
                          onComment: _openComments,
                          onShare: (p) => _showShareSheet(l10n, p),
                          onDelete: (id) => ref.read(feedProvider.notifier).deletePost(id),
                        ),
                      ]),
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 120)),
              ],
            ),
          ),
          Positioned(top: 0, left: 0, right: 0, child: _buildHeader(l10n, barsVisible, unreadNotifs)),
          Positioned(
            right: 14,
            bottom: safeBottom + 76,
            child: ValueListenableBuilder<bool>(
              valueListenable: _showTop,
              builder: (c, show, _) => show
                  ? GestureDetector(
                      onTap: _scrollToTop,
                      child: EntGlass(
                        radius: 30,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.arrow_upward_rounded, size: 15, color: _Ui.text(c)),
                          const SizedBox(width: 5),
                          Text('Haut de page', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: _Ui.text(c))),
                        ]),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeInOutCubic,
              offset: barsVisible ? Offset.zero : const Offset(0, 1.4),
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 180),
                opacity: barsVisible ? 1 : 0,
                child: _buildBottomNav(l10n, currentUser.id, unreadChats),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildHeader(AppLocalizations l10n, bool expanded, int unreadNotifs) {
    final feedType = ref.watch(_feedTypeProvider);
    final filtered = ref.watch(mixFilterProvider) != 'all' || ref.watch(_focusModeProvider);
    final feeds = {
      'foryou': _t(l10n, 'network_filter_foryou', 'Pour vous'),
      'network': _t(l10n, 'network_filter_network', 'Réseau'),
      'recent': _t(l10n, 'network_filter_recent', 'Récents'),
      'popular': _t(l10n, 'network_filter_popular', 'Populaires'),
    };
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
          decoration: BoxDecoration(color: _Ui.bg(context).withValues(alpha: 0.82), border: Border(bottom: BorderSide(color: _Ui.line(context)))),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeInOut,
              child: !expanded
                  ? const SizedBox(width: double.infinity)
                  : SizedBox(
                      height: 56,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(children: [
                          Text('THIX', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5, color: _Ui.text(context))),
                          const SizedBox(width: 12),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => showUnifiedSearchSheet(context),
                              child: Container(
                                height: 38,
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(color: _Ui.soft(context), borderRadius: BorderRadius.circular(Ent.rPill)),
                                child: Row(children: [
                                  Icon(Icons.search_rounded, size: 17, color: _Ui.grey(context)),
                                  const SizedBox(width: 6),
                                  Expanded(child: Text(_t(l10n, 'network_search_hint', 'Rechercher...'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: _Ui.grey(context)))),
                                ]),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Notifications',
                            onPressed: () => _safePush('/network/notifications'),
                            icon: Badge(
                              isLabelVisible: unreadNotifs > 0,
                              backgroundColor: _Ui.live,
                              label: Text(unreadNotifs > 99 ? '99+' : '$unreadNotifs'),
                              child: Icon(Icons.notifications_none_rounded, size: 22, color: _Ui.text(context)),
                            ),
                          ),
                          IconButton(tooltip: 'Langue', onPressed: () => showLanguageSheet(context), icon: Icon(Icons.translate_rounded, size: 21, color: _Ui.text(context))),
                        ]),
                      ),
                    ),
            ),
            SizedBox(
              height: 42,
              child: Row(children: [
                for (final e in feeds.entries)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _selectFeed(e.key),
                      child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                        Text(e.value, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: feedType == e.key ? FontWeight.w800 : FontWeight.w500, color: feedType == e.key ? _Ui.text(context) : _Ui.grey(context))),
                        const SizedBox(height: 9),
                        Container(height: 2.5, width: 34, color: feedType == e.key ? _Ui.emerald : Colors.transparent),
                      ]),
                    ),
                  ),
                IconButton(
                  tooltip: 'Filtres',
                  onPressed: () => _openFilters(l10n),
                  icon: Badge(isLabelVisible: filtered, smallSize: 7, backgroundColor: _Ui.live, child: Icon(Icons.tune_rounded, size: 20, color: _Ui.text(context))),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildStories(AppLocalizations l10n, String userId, String? avatarUrl, Set<String> liveHostIds, Set<String> onlineIds) {
    if (ref.watch(_loadingStoriesProvider)) {
      return SizedBox(
        height: 96,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(14),
          itemCount: 6,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (c, _) => Container(width: 60, decoration: BoxDecoration(color: _Ui.soft(c), shape: BoxShape.circle)),
        ),
      );
    }
    final mine = <NetworkStory>[];
    final grouped = <String, List<NetworkStory>>{};
    for (final s in ref.watch(_storiesProvider)) {
      if (s.userId == userId) {
        mine.add(s);
      } else {
        grouped.putIfAbsent(s.userId, () => []).add(s);
      }
    }
    final others = grouped.keys.toList();
    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
        itemCount: others.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (c, i) {
          if (i == 0) {
            return _StoryCircle(
              label: mine.isEmpty ? 'Votre story' : _t(l10n, 'nyika_you', 'Vous'),
              imageUrl: avatarUrl,
              hasStory: mine.isNotEmpty,
              isLive: liveHostIds.contains(userId),
              onTap: mine.isEmpty ? _openCreateStory : () => _openStories(mine),
              onAdd: _openCreateStory,
            );
          }
          final id = others[i - 1];
          final stories = grouped[id]!;
          return _StoryCircle(
            label: stories.first.userName.split(' ').first,
            imageUrl: stories.first.userAvatar,
            online: onlineIds.contains(id),
            isLive: liveHostIds.contains(id),
            onTap: () => _openStories(stories),
          );
        },
      ),
    );
  }

  // ✅ Composer + micro-chips colorées (comme la capture)
  Widget _buildComposer(AppLocalizations l10n, String? avatarUrl, String userId) {
    final isDark = _Ui.dark(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: _Ui.line(context)))),
      child: Column(
        children: [
          Row(children: [
            GestureDetector(
              onTap: () => _safePush('/network/profile/$userId'),
              child: Stack(clipBehavior: Clip.none, children: [
                EntAvatar(size: 40, imageUrl: avatarUrl),
                Positioned(
                  right: -3,
                  bottom: -3,
                  child: GestureDetector(
                    onTap: () => showAvailabilitySheet(context),
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(color: _Ui.bg(context), shape: BoxShape.circle, border: Border.all(color: _Ui.line(context))),
                      child: Icon(mixAvailability(ref.watch(myAvailabilityProvider).valueOrNull).icon, size: 11, color: _Ui.text(context)),
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                onTap: _openCreatePost,
                child: Container(
                  height: 40,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(color: _Ui.soft(context), borderRadius: BorderRadius.circular(Ent.rPill)),
                  child: Text(_t(l10n, 'network_quick_post_hint', 'Quoi de neuf ?'), style: TextStyle(fontSize: 13, color: _Ui.grey(context))),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _openCreatePost,
              child: Container(
                width: 40, height: 40,
                decoration: BoxDecoration(color: _Ui.emerald, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.edit_rounded, size: 18, color: Colors.white),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          Row(
            children: [
              _ComposerChip(
                icon: Icons.image_rounded,
                iconBg: const Color(0xFF7C3AED),
                chipBg: isDark ? _Ui.soft(context) : const Color(0xFFF3EEFF),
                label: 'Photo',
                onTap: _openCreatePost,
              ),
              const SizedBox(width: 6),
              _ComposerChip(
                icon: Icons.play_circle_rounded,
                iconBg: const Color(0xFFE11D48),
                chipBg: isDark ? _Ui.soft(context) : const Color(0xFFFDE8EC),
                label: 'Vidéo',
                onTap: _openCreatePost,
              ),
              const SizedBox(width: 6),
              _ComposerChip(
                icon: Icons.sensors_rounded,
                iconBg: const Color(0xFFEA580C),
                chipBg: isDark ? _Ui.soft(context) : const Color(0xFFFEF3E2),
                label: 'En direct',
                onTap: _openCreateAudioSpace,
              ),
              const SizedBox(width: 6),
              _ComposerChip(
                icon: Icons.group_rounded,
                iconBg: _Ui.emerald,
                chipBg: isDark ? _Ui.soft(context) : _Ui.emeraldPale,
                label: 'Groupe',
                onTap: () => _safePush('/chat/group/create'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ✅ Barre Hub compacte : Météo + Heure/Date + Live + Focus
  Widget _buildHubStrip(int lives, bool focus) {
    final now = DateTime.now();
    const jours = ['Lun.', 'Mar.', 'Mer.', 'Jeu.', 'Ven.', 'Sam.', 'Dim.'];
    const mois = ['Janv.', 'Févr.', 'Mars', 'Avr.', 'Mai', 'Juin', 'Juil.', 'Août', 'Sept.', 'Oct.', 'Nov.', 'Déc.'];
    final dateStr = '${jours[now.weekday - 1]} ${now.day} ${mois[now.month - 1]} · ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: _Ui.soft(context), borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  Icon(Icons.wb_cloudy_outlined, size: 15, color: _Ui.emerald),
                  const SizedBox(width: 6),
                  Text('30° Dar es Salaam', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _Ui.text(context))),
                  const Spacer(),
                  Icon(Icons.schedule_rounded, size: 13, color: _Ui.grey(context)),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      dateStr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: _Ui.grey(context)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _openCreateAudioSpace,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: lives > 0 ? _Ui.live.withValues(alpha: 0.10) : _Ui.soft(context),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 6, height: 6, decoration: BoxDecoration(color: lives > 0 ? _Ui.live : _Ui.grey(context), shape: BoxShape.circle)),
                const SizedBox(width: 5),
                Text('$lives Live', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: lives > 0 ? _Ui.live : _Ui.grey(context))),
              ]),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              ref.read(_focusModeProvider.notifier).state = !focus;
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: focus ? _Ui.emerald : _Ui.soft(context),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                focus ? Icons.visibility_rounded : Icons.visibility_outlined,
                size: 15,
                color: focus ? Colors.white : _Ui.text(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ✅ Radar compact blanc/verre (comme la capture)
  Widget _buildRadar(AppLocalizations l10n, List<dynamic> suggestions, Set<String> liveHostIds) {
    final count = suggestions.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: _Ui.bg(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _Ui.line(context)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 2))],
        ),
        child: Column(
          children: [
            Row(children: [
              Container(
                width: 38, height: 38,
                decoration: BoxDecoration(color: _Ui.soft(context), shape: BoxShape.circle, border: Border.all(color: _Ui.line(context))),
                child: Icon(Icons.radar_rounded, size: 20, color: _Ui.text(context)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('THIX Radar', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: _Ui.text(context))),
                    Text('Trouvez les profils autour de vous', style: TextStyle(fontSize: 10.5, color: _Ui.grey(context))),
                  ],
                ),
              ),
              GestureDetector(
                onTap: _scanRadar,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(color: _Ui.text(context), borderRadius: BorderRadius.circular(Ent.rPill)),
                  child: _scanning
                      ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: _Ui.bg(context)))
                      : Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.radar_rounded, size: 12, color: _Ui.bg(context)),
                          const SizedBox(width: 5),
                          Text(count > 0 ? '$count profils' : 'Scanner', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: _Ui.bg(context))),
                        ]),
                ),
              ),
            ]),
            if (suggestions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: suggestions.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (c, i) {
                      final u = suggestions[i];
                      final id = '${u.id}';
                      return GestureDetector(
                        onTap: () => _safePush('/network/profile/$id'),
                        child: Container(
                          padding: const EdgeInsets.only(left: 5, right: 4),
                          decoration: BoxDecoration(border: Border.all(color: _Ui.line(c)), borderRadius: BorderRadius.circular(Ent.rPill)),
                          child: Row(children: [
                            EntAvatar(size: 32, imageUrl: u.avatar as String?, isLive: liveHostIds.contains(id)),
                            const SizedBox(width: 6),
                            Text('${u.name}'.split(' ').first, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: _Ui.text(c))),
                            const SizedBox(width: 6),
                            GestureDetector(onTap: () => _connect(u), child: Padding(padding: const EdgeInsets.all(5), child: Icon(Icons.person_add_alt_1_rounded, size: 17, color: _Ui.text(c)))),
                            GestureDetector(onTap: () => setState(() => _dismissed.add(id)), child: Padding(padding: const EdgeInsets.all(5), child: Icon(Icons.close_rounded, size: 15, color: _Ui.grey(c)))),
                          ]),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSkeleton() {
    Widget bar(double width, double height) => Container(width: width, height: height, decoration: BoxDecoration(color: _Ui.soft(context), borderRadius: BorderRadius.circular(6)));
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        bar(150, 14),
        const SizedBox(height: 10),
        bar(double.infinity, 10),
        const SizedBox(height: 6),
        bar(220, 10),
        const SizedBox(height: 12),
        bar(double.infinity, 220),
      ]),
    );
  }

  Widget _buildMessage(String message) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(message, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: _Ui.grey(context))),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: _onRefresh,
            style: OutlinedButton.styleFrom(foregroundColor: _Ui.text(context), side: BorderSide(color: _Ui.line(context))),
            child: const Text('Actualiser'),
          ),
        ]),
      ),
    );
  }

  // ✅ Bottom nav capsule blanche en verre + bordure émeraude douce (comme photo 4)
  Widget _buildBottomNav(AppLocalizations l10n, String userId, int unread) {
    final isDark = _Ui.dark(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, MediaQuery.of(context).padding.bottom + 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(36),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            decoration: BoxDecoration(
              color: (isDark ? const Color(0xFF1C1C1E) : Colors.white).withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(36),
              border: Border.all(color: _Ui.emerald.withValues(alpha: isDark ? 0.30 : 0.18), width: 1.2),
              boxShadow: [
                BoxShadow(color: _Ui.emerald.withValues(alpha: isDark ? 0.40 : 0.14), blurRadius: 22, offset: const Offset(0, 8)),
              ],
            ),
            child: SizedBox(
              height: 64,
              child: Row(children: [
                _NavTab(icon: Icons.home_rounded, label: _t(l10n, 'network_nav_home', 'Accueil'), active: true, onTap: _onHomeTap),
                _NavTab(icon: Icons.apps_rounded, label: 'Services', onTap: () => _openAppsSheet(l10n, userId)),
                _NavTab(icon: Icons.add_box_outlined, label: 'Publier', onTap: _openCreatePost, onLongPress: _openQuickCreate),
                _NavTab(icon: Icons.chat_bubble_outline_rounded, label: 'THIX Chat', badge: unread, onTap: () => context.go('/chat')),
                _NavTab(icon: Icons.notifications_none_rounded, label: 'Alertes', onTap: () => _safePush('/network/notifications')),
                _NavTab(icon: Icons.person_outline_rounded, label: _t(l10n, 'nyika_nav_profile', 'Profil'), onTap: () => _safePush('/network/profile/$userId')),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// PAGER AUTEUR
// ════════════════════════════════════════════════════════════════════════════
class _AuthorPostPager extends ConsumerStatefulWidget {
  final NetworkPost post;
  final String currentProfileId;
  final bool isFirst;
  final Future<void> Function(String) onComment;
  final void Function(NetworkPost) onShare;
  final Future<void> Function(String) onDelete;
  const _AuthorPostPager({super.key, required this.post, required this.currentProfileId, required this.onComment, required this.onShare, required this.onDelete, this.isFirst = false});
  @override
  ConsumerState<_AuthorPostPager> createState() => _AuthorPostPagerState();
}

class _AuthorPostPagerState extends ConsumerState<_AuthorPostPager> {
  String? _shownId;
  double _dx = 0;
  int _moveDir = 0;
  String get _currentId => _shownId ?? widget.post.id;

  List<NetworkPost> _merged() {
    final authorPosts = ref.read(userPostsProvider(widget.post.userId)).valueOrNull ?? const <NetworkPost>[];
    final list = <NetworkPost>[widget.post];
    for (final p in authorPosts) {
      if (!list.any((x) => x.id == p.id)) list.add(p);
    }
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  void _go(int dir) {
    final posts = _merged();
    final idx = posts.indexWhere((p) => p.id == _currentId);
    final next = (idx + dir).clamp(0, posts.length - 1);
    if (posts.length < 2 || next == idx) {
      setState(() => _dx = 0);
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _moveDir = dir;
      _shownId = posts[next].id;
      _dx = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(userPostsProvider(widget.post.userId));
    final posts = _merged();
    final idx = posts.indexWhere((p) => p.id == _currentId);
    final safeIdx = idx < 0 ? 0 : idx;
    final shown = posts[safeIdx];
    return Stack(children: [
      GestureDetector(
        onHorizontalDragUpdate: (d) => setState(() => _dx = (_dx + d.delta.dx).clamp(-110.0, 110.0)),
        onHorizontalDragEnd: (d) {
          final v = d.velocity.pixelsPerSecond.dx;
          if (v < -320 || _dx < -46) {
            _go(1);
          } else if (v > 320 || _dx > 46) {
            _go(-1);
          } else {
            setState(() => _dx = 0);
          }
        },
        onHorizontalDragCancel: () => setState(() => _dx = 0),
        child: Transform.translate(
          offset: Offset(_dx * 0.25, 0),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, anim) {
              final dx = _moveDir >= 0 ? 0.12 : -0.12;
              return SlideTransition(position: Tween<Offset>(begin: Offset(dx, 0), end: Offset.zero).animate(anim), child: FadeTransition(opacity: anim, child: child));
            },
            child: PostCard(
              key: ValueKey('pager_${shown.id}'),
              post: shown,
              currentProfileId: widget.currentProfileId,
              isFirst: widget.isFirst && shown.id == widget.post.id,
              onLike: null,
              onComment: () => widget.onComment(shown.id),
              onShare: () => widget.onShare(shown),
              onDelete: () => widget.onDelete(shown.id),
              onRefresh: null,
            ),
          ),
        ),
      ),
      if (posts.length > 1)
        Positioned(
          right: 6,
          top: 0,
          bottom: 0,
          child: Center(
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(10)),
                child: Text('${safeIdx + 1}/${posts.length}', style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w800)),
              ),
            ),
          ),
        ),
    ]);
  }
}

// ════════════════════════════════════════════════════════════════════════════
// COMPOSANTS PRIVÉS
// ════════════════════════════════════════════════════════════════════════════
class _StoryCircle extends StatelessWidget {
  final String label;
  final String? imageUrl;
  final bool hasStory;
  final bool online;
  final bool isLive;
  final VoidCallback onTap;
  final VoidCallback? onAdd;
  const _StoryCircle({required this.label, required this.imageUrl, required this.onTap, this.onAdd, this.hasStory = true, this.online = false, this.isLive = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 66,
        child: Column(children: [
          Stack(clipBehavior: Clip.none, children: [
            EntAvatar(size: 62, imageUrl: imageUrl, isLive: isLive, showRing: hasStory),
            if (onAdd != null)
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: onAdd,
                  child: Container(width: 20, height: 20, decoration: BoxDecoration(color: _Ui.emerald, shape: BoxShape.circle, border: Border.all(color: _Ui.bg(context), width: 2)), child: Icon(Icons.add_rounded, size: 12, color: _Ui.bg(context))),
                ),
              ),
            if (online && !isLive)
              Positioned(bottom: 3, right: 3, child: Container(width: 12, height: 12, decoration: BoxDecoration(color: const Color(0xFF22C55E), shape: BoxShape.circle, border: Border.all(color: _Ui.bg(context), width: 2)))),
          ]),
          const SizedBox(height: 4),
          Text(isLive ? 'En direct' : label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: isLive ? _Ui.live : _Ui.text(context))),
        ]),
      ),
    );
  }
}

// ✅ Micro-chip colorée du composer
class _ComposerChip extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color chipBg;
  final String label;
  final VoidCallback onTap;
  const _ComposerChip({required this.icon, required this.iconBg, required this.chipBg, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 38,
          decoration: BoxDecoration(color: chipBg, borderRadius: BorderRadius.circular(12)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(padding: const EdgeInsets.all(5), decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(8)), child: Icon(icon, size: 13, color: Colors.white)),
              const SizedBox(width: 5),
              Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _Ui.text(context)))),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final int badge;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  const _NavTab({required this.icon, required this.label, required this.onTap, this.onLongPress, this.active = false, this.badge = 0});

  @override
  Widget build(BuildContext context) {
    final color = active ? _Ui.emerald : _Ui.grey(context);
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        onLongPress: onLongPress,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Badge(isLabelVisible: badge > 0, backgroundColor: _Ui.live, label: Text(badge > 9 ? '9+' : '$badge'), child: Icon(icon, size: 22, color: color)),
          const SizedBox(height: 3),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9.5, fontWeight: active ? FontWeight.w800 : FontWeight.w600, color: color)),
        ]),
      ),
    );
  }
}
