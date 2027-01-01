// lib/presentation/network/network_pro_home.dart
// ─────────────────────────────────────────────────────────────────────────────
// THIX HUB — Home « Fusion Premium v2 » (White Glass / Social Network)
// Palette : Blanc verre dépoli, noir/gris, zéro surcharge bleue.
// Top allégé : Stories + Composer compact + Hub Strip + Radar compact.
// Bottom Nav : 5 onglets avec labels explicites.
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

// ─── TOKENS LOCAUX WHITE GLASS ───────────────────────────────────────────────
class _SG {
  static const ink = Color(0xFF111827);
  static const grey = Color(0xFF6B7280);
  static const greyLight = Color(0xFF9CA3AF);
  static const surface = Color(0xFFF6F7F9);
  static const white = Colors.white;
  static const hairline = Color(0xFFE5E7EB);
  static const accent = Color(0xFF111827); // noir élégant
  static const live = Color(0xFFEF4444);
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
final _focusModeProvider = StateProvider<bool>((ref) => false); // Mode fil épuré
final _userNoteProvider = StateProvider<String>((ref) => 'Dispo pour collaborer ✨');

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
// VERRE DÉPOLI BLANC (Glass)
// ════════════════════════════════════════════════════════════════════════════
class EntGlass extends StatelessWidget {
  final Widget child;
  final double radius;
  final double alpha;
  final double blur;
  final EdgeInsetsGeometry? padding;
  final Color? tint;
  const EntGlass({super.key, required this.child, this.radius = Ent.rLg, this.alpha = 0.78, this.blur = 18, this.padding, this.tint});
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: (tint ?? (isDark ? const Color(0xFF17181C) : Colors.white)).withValues(alpha: isDark ? 0.82 : alpha),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.95),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.05), blurRadius: 18, offset: const Offset(0, 4)),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// AVATAR (épuré, anneau neutre)
// ════════════════════════════════════════════════════════════════════════════
class EntAvatar extends StatelessWidget {
  final double size;
  final String? imageUrl;
  final bool isLive;
  final bool showRing;
  final bool ringSeen;
  const EntAvatar({super.key, required this.size, this.imageUrl, this.isLive = false, this.showRing = false, this.ringSeen = false});
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Widget avatar = Container(
      width: size,
      height: size,
      padding: showRing ? const EdgeInsets.all(2) : EdgeInsets.zero,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: (showRing && !ringSeen && !isLive)
            ? const LinearGradient(colors: [Color(0xFF111827), Color(0xFF6B7280)])
            : null,
        color: (showRing && !ringSeen && !isLive) ? null : const Color(0xFFE5E7EB),
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: isLive ? _SG.live : (isDark ? const Color(0xFF17181C) : Colors.white), width: 1.6),
        ),
        child: ClipOval(
          child: (imageUrl != null && imageUrl!.isNotEmpty)
              ? CachedNetworkImage(
                  imageUrl: imageUrl!,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(color: const Color(0xFFF3F4F6)),
                  errorWidget: (_, __, ___) => const Icon(Icons.person_rounded, color: _SG.greyLight),
                )
              : const Icon(Icons.person_rounded, color: _SG.greyLight),
        ),
      ),
    );
    if (isLive) {
      return Container(
        padding: const EdgeInsets.all(2),
        decoration: const BoxDecoration(shape: BoxShape.circle, color: _SG.live),
        child: avatar,
      );
    }
    return avatar;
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
    final bg = (coverUrl != null && coverUrl!.isNotEmpty) ? coverUrl : (avatarUrl != null && avatarUrl!.isNotEmpty ? avatarUrl : null);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 100,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 10, offset: const Offset(0, 3))],
        ),
        child: Stack(children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: bg != null
                  ? CachedNetworkImage(imageUrl: bg, fit: BoxFit.cover, errorWidget: (_, __, ___) => Container(color: const Color(0xFFE5E7EB)))
                  : Container(color: const Color(0xFFE5E7EB)),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black.withValues(alpha: 0.65)]),
              ),
            ),
          ),
          Positioned(top: 8, left: 8, child: EntAvatar(size: 28, imageUrl: avatarUrl, isLive: isLive, showRing: !isMe && !isLive)),
          Positioned(
            bottom: 8, left: 8, right: 8,
            child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11)),
          ),
        ]),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// LOGO THIX (Noir/Blanc minimal)
// ════════════════════════════════════════════════════════════════════════════
class _ThixLogo extends StatelessWidget {
  final double size;
  const _ThixLogo({this.size = 34});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _SG.ink,
        borderRadius: BorderRadius.circular(size * 0.30),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Stack(children: [
        Center(child: Text('T', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: size * 0.52, height: 1))),
        Positioned(
          top: size * 0.16, right: size * 0.16,
          child: Container(width: size * 0.13, height: size * 0.13, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
        ),
      ]),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// RADAR ART (Noir/Gris)
// ════════════════════════════════════════════════════════════════════════════
class _RadarArt extends StatelessWidget {
  final double size;
  final Color color;
  const _RadarArt({this.size = 26, this.color = _SG.ink});
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _RadarPainter(color)));
}

class _RadarPainter extends CustomPainter {
  final Color color;
  _RadarPainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 1.6;
    final c = size.center(Offset.zero);
    for (final f in [0.46, 0.30, 0.15]) {
      canvas.drawCircle(c, size.width * f, stroke);
    }
    final needle = Paint()..color = color..strokeWidth = 1.8..strokeCap = StrokeCap.round;
    canvas.drawLine(c, c + Offset(size.width * 0.32, -size.width * 0.32), needle);
  }
  @override
  bool shouldRepaint(covariant _RadarPainter old) => old.color != color;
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
  final ScrollController _storyController = ScrollController();
  DateTime? _lastRefreshTime;
  static const _refreshCooldown = Duration(seconds: 60);
  bool _isLoadingMore = false;
  bool _scanning = false;
  int _activeNav = 0;
  Timer? _scrollDebounce;
  Timer? _navStopTimer;
  Timer? _suggestionTimer;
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

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    _scrollDebounce?.cancel();
    _scrollDebounce = Timer(const Duration(milliseconds: 150), () {
      if (pos.pixels >= pos.maxScrollExtent - 700 && !_isLoadingMore) {
        final notifier = ref.read(feedProvider.notifier);
        if (!ref.read(feedProvider).isLoading && notifier.hasMore) {
          _isLoadingMore = true;
          notifier.loadMore().whenComplete(() { if (mounted) _isLoadingMore = false; });
        }
      }
      final dir = pos.userScrollDirection;
      final bars = ref.read(_navVisibleProvider.notifier);
      if (dir == ScrollDirection.reverse) { if (bars.state) bars.state = false; }
      else if (dir == ScrollDirection.forward) { if (!bars.state) bars.state = true; }
    });
    _navStopTimer?.cancel();
    _navStopTimer = Timer(const Duration(milliseconds: 250), () {
      if (mounted) { final bars = ref.read(_navVisibleProvider.notifier); if (!bars.state) bars.state = true; }
    });
  }

  Future<void> _init() async {
    final now = DateTime.now();
    final needsRefresh = _lastRefreshTime == null || now.difference(_lastRefreshTime!) > _refreshCooldown;
    final feedType = ref.read(_feedTypeProvider);
    await ref.read(feedProvider.notifier).loadFeed(feedType: feedType, force: needsRefresh);
    if (needsRefresh) _lastRefreshTime = now;
    await Future.wait([_loadStories(), _loadSuggestions()]);
  }

  Future<void> _loadStories() async {
    try {
      final data = await ref.read(networkServiceProvider).getActiveStories();
      ref.read(_storiesProvider.notifier).state = data;
      ref.read(_loadingStoriesProvider.notifier).state = false;
    } catch (e) {
      debugPrint('[Stories] Load error: $e');
      ref.read(_loadingStoriesProvider.notifier).state = false;
    }
  }

  Future<void> _loadSuggestions() async {
    try {
      final data = await ref.read(networkServiceProvider).getSuggestedConnections(limit: 30);
      final current = ref.read(_suggestionsProvider);
      final merged = [...current, ...data].take(_maxSuggestions).toList();
      ref.read(_suggestionsProvider.notifier).state = merged;
      _shuffleSuggestions();
      _suggestionTimer?.cancel();
      if (_suggestionRefreshCount < _maxSuggestionRefreshes) {
        _suggestionTimer = Timer.periodic(const Duration(minutes: 1), (_) {
          _suggestionRefreshCount++;
          if (_suggestionRefreshCount >= _maxSuggestionRefreshes) _suggestionTimer?.cancel();
          else _shuffleSuggestions();
        });
      }
    } catch (e) { debugPrint('[Suggestions] Load error: $e'); }
  }

  void _shuffleSuggestions() {
    final suggestions = ref.read(_suggestionsProvider);
    if (suggestions.isEmpty || !mounted) return;
    final list = List<dynamic>.from(suggestions)..shuffle(Random());
    ref.read(_suggestionsProvider.notifier).state = list.take(10).toList();
  }

  Future<void> _scanRadar() async {
    if (_scanning) return;
    HapticFeedback.mediumImpact();
    setState(() => _scanning = true);
    ref.read(_suggestionsProvider.notifier).state = [];
    await _loadSuggestions();
    await Future.delayed(const Duration(milliseconds: 700));
    if (mounted) setState(() => _scanning = false);
  }

  Future<void> _connect(dynamic u) async {
    final id = '${u.id}';
    final name = '${u.name}'.split(' ').first;
    HapticFeedback.selectionClick();
    ref.read(_suggestionsProvider.notifier).state = ref.read(_suggestionsProvider).where((s) => '${s.id}' != id).toList();
    try {
      await ref.read(networkServiceProvider).sendConnectionRequest(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: _SG.ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
        content: Text('Demande envoyée à $name'),
      ));
    } catch (e) {
      debugPrint('[Radar] connect error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _SG.live,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
          content: const Text('Connexion impossible. Réessayez.'),
        ));
      }
    }
  }

  Future<void> _onRefresh() async {
    HapticFeedback.mediumImpact();
    final feedType = ref.read(_feedTypeProvider);
    await ref.read(feedProvider.notifier).loadFeed(feedType: feedType, force: true);
    _lastRefreshTime = DateTime.now();
    await Future.wait([_loadStories(), _loadSuggestions()]);
    ref.invalidate(activeLiveSessionsProvider);
    ref.invalidate(hubMixSourcesProvider);
    ref.invalidate(weatherProvider);
    ref.invalidate(discoveryFeedQueueProvider);
    ref.invalidate(discoverySectionProvider);
  }

  Future<void> _openCreateStory() async {
    final ok = await CreateStoryDialog.show(context);
    if (ok == true && mounted) { HapticFeedback.mediumImpact(); await _loadStories(); }
  }

  void _openCreatePost() { HapticFeedback.selectionClick(); CreatePostDialog.show(context); }

  void _openCreateAudioSpace() {
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => const CreateAudioSpaceSheet());
  }

  void _safePush(String path) { if (!mounted) return; try { context.push(path); } catch (e) { debugPrint('[Nav] Push error: $e'); } }

  void _openApp(_ThixApp app) {
    HapticFeedback.selectionClick();
    if (app.route == '/network') {
      _scrollController.animateTo(0, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
      return;
    }
    if (app.route == '/discover') {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DiscoveryPage()));
      return;
    }
    _safePush(app.route);
  }

  void _openChat() { HapticFeedback.selectionClick(); try { context.go('/chat'); } catch (e) { debugPrint('[Nav] Chat error: $e'); } }
  void _openLanguageSheet() { HapticFeedback.selectionClick(); showLanguageSheet(context); }
  void _openUnifiedSearch() { HapticFeedback.selectionClick(); showUnifiedSearchSheet(context); }
  void _openSavedSheet() { HapticFeedback.selectionClick(); showSavedItemsSheet(context); }

  void _scrollStoriesToEnd() {
    if (!_storyController.hasClients) return;
    final pos = _storyController.position;
    final atEnd = pos.pixels >= pos.maxScrollExtent - 24;
    _storyController.animateTo(atEnd ? 0 : pos.maxScrollExtent, duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
  }

  Future<void> _openComments(String postId) async => _safePush('/network/comments/$postId');

  @override
  void dispose() {
    _scrollController.dispose();
    _storyController.dispose();
    _scrollDebounce?.cancel();
    _navStopTimer?.cancel();
    _suggestionTimer?.cancel();
    super.dispose();
  }

  // ─── FEATURE AVANCÉE : Notes éphémères ─────────────────────────────────────
  void _editNoteSheet() {
    final ctrl = TextEditingController(text: ref.read(_userNoteProvider));
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: EntGlass(
          radius: 24,
          alpha: 0.94,
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Note éphémère (24h)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _SG.ink)),
              const SizedBox(height: 8),
              TextField(
                controller: ctrl,
                maxLength: 60,
                style: const TextStyle(fontSize: 14, color: _SG.ink),
                decoration: InputDecoration(
                  hintText: 'Ex: Dispo pour un projet...',
                  filled: true,
                  fillColor: const Color(0xFFF3F4F6),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: _SG.ink, foregroundColor: Colors.white),
                  onPressed: () {
                    ref.read(_userNoteProvider.notifier).state = ctrl.text.trim().isEmpty ? 'Dispo ✨' : ctrl.text.trim();
                    Navigator.pop(ctx);
                  },
                  child: const Text('Publier la note'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── FEATURE AVANCÉE : Bottom Sheet Radar compact ──────────────────────────
  void _openRadarSheet(Set<String> liveHostIds) {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Consumer(
        builder: (c, r, _) {
          final suggestions = r.watch(_suggestionsProvider);
          return EntGlass(
            radius: 28,
            alpha: 0.96,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 36, height: 4, decoration: BoxDecoration(color: _SG.greyLight.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(4))),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const _RadarArt(size: 28, color: _SG.ink),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('THIX Radar · Proximité', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: _SG.ink)),
                            Text('Découvrez des profils autour de vous', style: TextStyle(fontSize: 11.5, color: _SG.grey)),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () { _scanRadar(); },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(color: _SG.ink, borderRadius: BorderRadius.circular(100)),
                          child: _scanning
                              ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Text('Scanner', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (suggestions.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text('Appuyez sur Scanner pour détecter des profils.', style: TextStyle(color: _SG.grey, fontSize: 12.5)),
                    )
                  else
                    SizedBox(
                      height: 140,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: suggestions.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (_, i) {
                          final u = suggestions[i];
                          final name = '${u.name}';
                          final avatar = u.avatar as String?;
                          final id = '${u.id}';
                          return Container(
                            width: 120,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: _SG.hairline),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                EntAvatar(size: 48, imageUrl: avatar, isLive: liveHostIds.contains(id)),
                                const SizedBox(height: 8),
                                Text(name.split(' ').first, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: _SG.ink)),
                                const SizedBox(height: 8),
                                GestureDetector(
                                  onTap: () => _connect(u),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                    decoration: BoxDecoration(color: _SG.ink, borderRadius: BorderRadius.circular(100)),
                                    child: const Text('Connecter', style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800)),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── FEATURE AVANCÉE : Services / Apps Sheet épuré ─────────────────────────
  void _openAppsSheet(AppLocalizations l10n) {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => EntGlass(
        radius: 26,
        alpha: 0.97,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(color: _SG.greyLight.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(4)))),
                const SizedBox(height: 12),
                const Row(children: [
                  _ThixLogo(size: 26),
                  SizedBox(width: 8),
                  Text('Tous les services THIX', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: _SG.ink)),
                ]),
                const SizedBox(height: 12),
                Flexible(
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 10, crossAxisSpacing: 8, childAspectRatio: 0.85),
                    itemCount: _kThixApps.length,
                    itemBuilder: (c, i) {
                      final app = _kThixApps[i];
                      return GestureDetector(
                        onTap: () { Navigator.pop(ctx); _openApp(app); },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 44, height: 44,
                              decoration: BoxDecoration(color: const Color(0xFFF3F4F6), shape: BoxShape.circle, border: Border.all(color: _SG.hairline)),
                              child: Icon(app.icon, size: 20, color: _SG.ink),
                            ),
                            const SizedBox(height: 5),
                            Text(app.label, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: _SG.ink)),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final authAsync = ref.watch(authControllerProvider);
    final feedAsync = ref.watch(feedProvider);
    final currentUser = authAsync.valueOrNull;
    final liveSessions = ref.watch(activeLiveSessionsProvider).valueOrNull ?? const <Map<String, dynamic>>[];
    final liveHostIds = liveSessions.map((s) => s['host_id']?.toString() ?? '').where((id) => id.isNotEmpty).toSet();
    final onlineIds = ref.watch(presenceProvider).onlineUserIds;
    final unreadChats = ref.watch(chatListProvider).totalUnread;
    final barsVisible = ref.watch(_navVisibleProvider);
    final focusMode = ref.watch(_focusModeProvider);

    if (currentUser == null) {
      return const Scaffold(
        backgroundColor: _SG.surface,
        body: Center(child: CircularProgressIndicator(strokeWidth: 2.5, color: _SG.ink)),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dividerColor = isDark ? Colors.white.withValues(alpha: 0.08) : _SG.hairline;
    final topPad = MediaQuery.of(context).padding.top + 56;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) { if (didPop) return; context.go('/'); },
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF0E0F11) : _SG.surface,
        body: Stack(
          children: [
            // Fond épuré (plus de gros dégradé bleu/vert)
            Positioned(
              top: 0, left: 0, right: 0, height: 180,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: isDark
                        ? [const Color(0xFF17181C), const Color(0xFF0E0F11)]
                        : [Colors.white, _SG.surface],
                  ),
                ),
              ),
            ),
            RefreshIndicator(
              color: _SG.ink,
              backgroundColor: Colors.white,
              onRefresh: _onRefresh,
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                slivers: [
                  SliverToBoxAdapter(child: SizedBox(height: topPad)),

                  // 1. STORIES compactes (hauteur 88)
                  SliverToBoxAdapter(child: _buildStories(l10n, currentUser.id, liveHostIds, currentUser.photoUrl, onlineIds)),

                  // 2. COMPOSER compact (1 seule barre + micro chips)
                  SliverToBoxAdapter(child: _buildComposer(l10n, currentUser.photoUrl, currentUser.id)),

                  // 3. HUB STRIP compact : Météo + Heure + Live + Mode Focus
                  SliverToBoxAdapter(child: _buildHubStrip(l10n, liveSessions.length, focusMode)),

                  // 4. RADAR COMPACT (48px au lieu du gros bloc bleu)
                  if (!focusMode) ...[
                    SliverToBoxAdapter(child: _buildCompactRadarBar(l10n, liveHostIds)),
                    SliverToBoxAdapter(child: _buildCompactAppsRail(l10n)),
                    const SliverToBoxAdapter(child: AudioSpacesStrip()),
                  ],

                  // 5. FEED HEADER unifié (1 seule rangée de filtres)
                  SliverToBoxAdapter(child: _buildFeedHeader(l10n)),

                  // 6. FLUX
                  feedAsync.when(
                    loading: () => SliverToBoxAdapter(child: _buildShimmerFeed(context, dividerColor)),
                    error: (e, _) => SliverToBoxAdapter(
                      child: ColoredBox(
                        color: isDark ? const Color(0xFF17181C) : Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Center(
                            child: Text(_t(l10n, 'network_error_generic', 'Erreur : $e', args: ['$e']), style: const TextStyle(color: _SG.live, fontSize: 12.5)),
                          ),
                        ),
                      ),
                    ),
                    data: (posts) => SmartMixSliver(
                      posts: posts,
                      suggestions: ref.watch(_suggestionsProvider).whereType<NetworkConnection>().toList(),
                      currentUserId: currentUser.id,
                      onConnect: _connect,
                      discoveryBuilder: (c, i) => DiscoveryFeedSlot(index: i ~/ 3),
                      emptyState: ColoredBox(color: isDark ? const Color(0xFF17181C) : Colors.white, child: _buildEmpty(l10n)),
                      postBuilder: (c, post, isFirst) => ColoredBox(
                        color: isDark ? const Color(0xFF17181C) : Colors.white,
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          if (!isFirst) Container(height: 1, color: dividerColor),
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
                  const SliverToBoxAdapter(child: SizedBox(height: 104)),
                ],
              ),
            ),

            // HEADER FLOATING GLASS
            Positioned(
              top: 0, left: 0, right: 0,
              child: AnimatedSlide(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeInOutCubic,
                offset: barsVisible ? Offset.zero : const Offset(0, -1.2),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: barsVisible ? 1 : 0,
                  child: IgnorePointer(ignoring: !barsVisible, child: _buildHeader(l10n)),
                ),
              ),
            ),

            // BOTTOM NAV AVEC LABELS EXPLICITES
            Positioned(
              left: 0, right: 0, bottom: 0,
              child: AnimatedSlide(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeInOutCubic,
                offset: barsVisible ? Offset.zero : const Offset(0, 1.4),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: barsVisible ? 1 : 0,
                  child: IgnorePointer(ignoring: !barsVisible, child: _buildBottomNav(l10n, currentUser.id, unreadChats)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── HEADER WHITE GLASS ────────────────────────────────────────────────────
  Widget _buildHeader(AppLocalizations l10n) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final top = MediaQuery.of(context).padding.top;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            color: (isDark ? const Color(0xFF17181C) : Colors.white).withValues(alpha: isDark ? 0.85 : 0.88),
            border: Border(bottom: BorderSide(color: isDark ? Colors.white.withValues(alpha: 0.06) : _SG.hairline, width: 1)),
          ),
          padding: EdgeInsets.fromLTRB(14, top + 8, 12, 8),
          child: SizedBox(
            height: 40,
            child: Row(
              children: [
                const _ThixLogo(size: 32),
                const SizedBox(width: 8),
                Text('THIX', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 1.0, color: isDark ? Colors.white : _SG.ink)),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: _openUnifiedSearch,
                    child: Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF22242A) : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.06) : _SG.hairline),
                      ),
                      child: Row(children: [
                        Icon(Icons.search_rounded, size: 16, color: isDark ? Colors.white60 : _SG.grey),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _t(l10n, 'network_search_hint', 'Rechercher...'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12.5, color: isDark ? Colors.white60 : _SG.grey),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _HeaderBtn(icon: Icons.notifications_none_rounded, badgeDot: true, onTap: () => _safePush('/network/notifications')),
                const SizedBox(width: 6),
                _HeaderBtn(icon: Icons.translate_rounded, onTap: _openLanguageSheet),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── STORIES COMPACTES + NOTE ÉPHÉMÈRE ─────────────────────────────────────
  Widget _buildStories(AppLocalizations l10n, String currentUserId, Set<String> liveHostIds, String? avatarUrl, Set<String> onlineIds) {
    final loading = ref.watch(_loadingStoriesProvider);
    final stories = ref.watch(_storiesProvider);
    final note = ref.watch(_userNoteProvider);

    if (loading) {
      return SizedBox(
        height: 90,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
          itemCount: 5,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (_, __) => Column(
            children: [
              Container(width: 56, height: 56, decoration: const BoxDecoration(color: Color(0xFFE5E7EB), shape: BoxShape.circle)),
              const SizedBox(height: 6),
              Container(width: 38, height: 7, decoration: BoxDecoration(color: const Color(0xFFE5E7EB), borderRadius: BorderRadius.circular(4))),
            ],
          ),
        ),
      );
    }

    final myStories = stories.where((s) => s.userId == currentUserId).toList();
    final Map<String, List<NetworkStory>> grouped = {};
    for (final s in stories) {
      if (s.userId != currentUserId) grouped.putIfAbsent(s.userId, () => []).add(s);
    }
    final others = grouped.keys.toList();

    return SizedBox(
      height: 92,
      child: Stack(
        children: [
          ListView.separated(
            controller: _storyController,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(14, 2, 46, 2),
            itemCount: others.length + 1,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (c, i) {
              if (i == 0) {
                final hasMine = myStories.isNotEmpty;
                return GestureDetector(
                  onTap: hasMine
                      ? () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => StoryViewer(stories: myStories, initialIndex: 0)))
                      : _openCreateStory,
                  onLongPress: _editNoteSheet,
                  child: SizedBox(
                    width: 66,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(clipBehavior: Clip.none, children: [
                          EntAvatar(
                            size: 58,
                            imageUrl: hasMine ? (myStories.first.userAvatar ?? avatarUrl) : avatarUrl,
                            showRing: true,
                            isLive: liveHostIds.contains(currentUserId),
                          ),
                          // Bulle de Note éphémère
                          Positioned(
                            top: -6, left: -4, right: -4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: _SG.hairline),
                                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 4, offset: const Offset(0, 1))],
                              ),
                              child: Text(
                                note,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 7.5, fontWeight: FontWeight.w700, color: _SG.ink),
                              ),
                            ),
                          ),
                          if (hasMine)
                            Positioned(
                              bottom: -2, right: -2,
                              child: GestureDetector(
                                onTap: _openCreateStory,
                                child: Container(
                                  width: 20, height: 20,
                                  decoration: BoxDecoration(color: _SG.ink, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.8)),
                                  child: const Icon(Icons.add_rounded, size: 12, color: Colors.white),
                                ),
                              ),
                            ),
                        ]),
                        const SizedBox(height: 6),
                        const Text('Vous', maxLines: 1, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: _SG.ink)),
                      ],
                    ),
                  ),
                );
              }
              final userId = others[i - 1];
              final userStories = grouped[userId]!;
              final first = userStories.first;
              return GestureDetector(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => StoryViewer(stories: userStories, initialIndex: 0))),
                child: SizedBox(
                  width: 66,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      EntAvatar(
                        size: 58,
                        imageUrl: first.userAvatar,
                        showRing: true,
                        isLive: liveHostIds.contains(userId),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        first.userName.split(' ').first,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: _SG.grey),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          Positioned(
            right: 8, top: 14,
            child: GestureDetector(
              onTap: _scrollStoriesToEnd,
              child: Container(
                width: 28, height: 28,
                decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: _SG.hairline), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 6, offset: const Offset(0, 2))]),
                child: const Icon(Icons.chevron_right_rounded, size: 17, color: _SG.ink),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── COMPOSER COMPACT (1 barre + micro-chips) ──────────────────────────────
  Widget _buildComposer(AppLocalizations l10n, String? avatarUrl, String currentUserId) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 2, 12, 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _SG.hairline),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => _safePush('/network/profile/$currentUserId'),
                child: Stack(clipBehavior: Clip.none, children: [
                  EntAvatar(size: 38, imageUrl: avatarUrl),
                  Positioned(
                    right: -2, bottom: -2,
                    child: GestureDetector(
                      onTap: () => showAvailabilitySheet(context),
                      child: Container(
                        width: 16, height: 16,
                        decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: _SG.hairline)),
                        child: Icon(mixAvailability(ref.watch(myAvailabilityProvider).valueOrNull).icon, size: 9, color: _SG.ink),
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
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(100)),
                    child: Text(
                      _t(l10n, 'network_quick_post_hint', 'Quoi de neuf ?'),
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _SG.grey),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _openCreatePost,
                child: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(color: _SG.ink, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.edit_rounded, size: 17, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _MiniActionChip(icon: Icons.image_outlined, label: 'Photo', onTap: _openCreatePost),
              const SizedBox(width: 6),
              _MiniActionChip(icon: Icons.videocam_outlined, label: 'Vidéo', onTap: _openCreatePost),
              const SizedBox(width: 6),
              _MiniActionChip(icon: Icons.sensors_rounded, label: 'Live', onTap: _openCreateAudioSpace),
              const SizedBox(width: 6),
              _MiniActionChip(icon: Icons.group_outlined, label: 'Groupe', onTap: () => _safePush('/chat/group/create')),
            ],
          ),
        ],
      ),
    );
  }

  // ─── HUB STRIP : Météo + Heure + Live + Mode Focus ─────────────────────────
  Widget _buildHubStrip(AppLocalizations l10n, int lives, bool focusMode) {
    final now = DateTime.now();
    final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _SG.hairline),
              ),
              child: Row(
                children: [
                  const Icon(Icons.wb_cloudy_outlined, size: 15, color: _SG.grey),
                  const SizedBox(width: 6),
                  const Text('30° Dar es Salaam', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _SG.ink)),
                  const Spacer(),
                  const Icon(Icons.schedule_rounded, size: 13, color: _SG.greyLight),
                  const SizedBox(width: 4),
                  Text(timeStr, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _SG.grey)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Badge Lives compact
          GestureDetector(
            onTap: _openCreateAudioSpace,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: lives > 0 ? _SG.live.withValues(alpha: 0.10) : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: lives > 0 ? _SG.live.withValues(alpha: 0.3) : _SG.hairline),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 6, height: 6, decoration: BoxDecoration(color: lives > 0 ? _SG.live : _SG.greyLight, shape: BoxShape.circle)),
                  const SizedBox(width: 5),
                  Text('$lives Live', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: lives > 0 ? _SG.live : _SG.grey)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Mode Focus
          GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              ref.read(_focusModeProvider.notifier).state = !focusMode;
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: focusMode ? _SG.ink : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: focusMode ? _SG.ink : _SG.hairline),
              ),
              child: Icon(
                focusMode ? Icons.visibility_rounded : Icons.visibility_outlined,
                size: 15,
                color: focusMode ? Colors.white : _SG.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── RADAR COMPACT (remplace le gros bandeau bleu) ─────────────────────────
  Widget _buildCompactRadarBar(AppLocalizations l10n, Set<String> liveHostIds) {
    final count = ref.watch(_suggestionsProvider).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: GestureDetector(
        onTap: () => _openRadarSheet(liveHostIds),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _SG.hairline),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: Row(
            children: [
              Container(
                width: 34, height: 34,
                decoration: BoxDecoration(color: const Color(0xFFF3F4F6), shape: BoxShape.circle, border: Border.all(color: _SG.hairline)),
                child: const Center(child: _RadarArt(size: 20, color: _SG.ink)),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('THIX Radar', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _SG.ink)),
                    Text('Trouvez les profils autour de vous', style: TextStyle(fontSize: 10.5, color: _SG.grey)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: _SG.ink, borderRadius: BorderRadius.circular(100)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_scanning)
                      const SizedBox(width: 10, height: 10, child: CircularProgressIndicator(strokeWidth: 1.8, color: Colors.white))
                    else
                      const Icon(Icons.radar_rounded, size: 12, color: Colors.white),
                    const SizedBox(width: 4),
                    Text(count > 0 ? '$count profils' : 'Scanner', style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── APPS RAIL COMPACT ─────────────────────────────────────────────────────
  Widget _buildCompactAppsRail(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SizedBox(
        height: 68,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: _kThixApps.length + 1,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (c, i) {
            if (i == 0) {
              return GestureDetector(
                onTap: () => _openAppsSheet(l10n),
                child: Container(
                  width: 58,
                  decoration: BoxDecoration(color: _SG.ink, borderRadius: BorderRadius.circular(16)),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.grid_view_rounded, size: 18, color: Colors.white),
                      SizedBox(height: 4),
                      Text('Tout', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.white)),
                    ],
                  ),
                ),
              );
            }
            final app = _kThixApps[i - 1];
            return GestureDetector(
              onTap: () => _openApp(app),
              child: Container(
                width: 58,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: _SG.hairline)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(app.icon, size: 18, color: _SG.ink),
                    const SizedBox(height: 4),
                    Text(app.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: _SG.grey)),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ─── FEED HEADER UNIFIÉ (1 seule rangée de filtres) ────────────────────────
  Widget _buildFeedHeader(AppLocalizations l10n) {
    final feedType = ref.watch(_feedTypeProvider);
    final mixFilter = ref.watch(mixFilterProvider);
    final savedCount = ref.watch(savedItemsProvider).valueOrNull?.length ?? 0;

    final filters = {
      'foryou': _t(l10n, 'network_filter_foryou', 'Pour vous'),
      'network': _t(l10n, 'network_filter_network', 'Réseau'),
      'recent': _t(l10n, 'network_filter_recent', 'Récents'),
      'popular': _t(l10n, 'network_filter_popular', 'Populaires'),
    };

    final mixTabs = {
      'all': 'Tout',
      'news': 'Actus',
      'market': 'Market',
      'opps': 'Opps',
      'learning': 'Learning',
      'videos': 'Vidéos',
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
      child: Column(
        children: [
          Row(
            children: [
              Text(_t(l10n, 'nyika_feed_title', "Fil d'actualité"), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: _SG.ink)),
              const Spacer(),
              GestureDetector(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DiscoveryPage())),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(100), border: Border.all(color: _SG.hairline)),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.explore_outlined, size: 12, color: _SG.ink),
                    SizedBox(width: 4),
                    Text('Découvrir', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: _SG.ink)),
                  ]),
                ),
              ),
              GestureDetector(
                onTap: _openSavedSheet,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(100), border: Border.all(color: _SG.hairline)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.bookmark_outline_rounded, size: 12, color: _SG.ink),
                    const SizedBox(width: 4),
                    Text('$savedCount', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: _SG.ink)),
                  ]),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 30,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                // Filtres source
                ...filters.entries.map((e) {
                  final active = feedType == e.key;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: GestureDetector(
                      onTap: () {
                        if (active) return;
                        ref.read(_feedTypeProvider.notifier).state = e.key;
                        ref.read(feedProvider.notifier).loadFeed(feedType: e.key, force: true);
                        _lastRefreshTime = DateTime.now();
                        HapticFeedback.lightImpact();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: active ? _SG.ink : Colors.white,
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(color: active ? _SG.ink : _SG.hairline),
                        ),
                        child: Text(e.value, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: active ? Colors.white : _SG.grey)),
                      ),
                    ),
                  );
                }),
                Container(width: 1, margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6), color: _SG.hairline),
                // Filtres Mix
                ...mixTabs.entries.map((e) {
                  final active = mixFilter == e.key;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: GestureDetector(
                      onTap: () {
                        ref.read(mixFilterProvider.notifier).state = e.key;
                        HapticFeedback.lightImpact();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: active ? const Color(0xFFE5E7EB) : Colors.transparent,
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(color: active ? _SG.ink.withValues(alpha: 0.25) : _SG.hairline),
                        ),
                        child: Text(e.value, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: active ? _SG.ink : _SG.grey)),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerFeed(BuildContext context, Color dividerColor) {
    return _Shimmer(
      child: Column(
        children: List.generate(
          2,
          (i) => Column(children: [
            if (i > 0) Container(height: 1, color: dividerColor),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(width: 38, height: 38, decoration: const BoxDecoration(color: Color(0xFFE5E7EB), shape: BoxShape.circle)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(height: 11, width: 120, decoration: BoxDecoration(color: const Color(0xFFE5E7EB), borderRadius: BorderRadius.circular(5))),
                      const SizedBox(height: 5),
                      Container(height: 8, width: 70, decoration: BoxDecoration(color: const Color(0xFFE5E7EB), borderRadius: BorderRadius.circular(4))),
                    ]),
                  ),
                ]),
                const SizedBox(height: 14),
                Container(height: 9, decoration: BoxDecoration(color: const Color(0xFFE5E7EB), borderRadius: BorderRadius.circular(4))),
                const SizedBox(height: 5),
                Container(height: 9, width: 200, decoration: BoxDecoration(color: const Color(0xFFE5E7EB), borderRadius: BorderRadius.circular(4))),
                const SizedBox(height: 14),
                Container(height: 140, decoration: BoxDecoration(color: const Color(0xFFE5E7EB), borderRadius: BorderRadius.circular(14))),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildEmpty(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(children: [
        Container(padding: const EdgeInsets.all(16), decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFF3F4F6)), child: const Icon(Icons.feed_outlined, size: 26, color: _SG.ink)),
        const SizedBox(height: 10),
        Text(_t(l10n, 'network_empty_feed', 'Rien à afficher pour le moment'), style: const TextStyle(color: _SG.grey, fontWeight: FontWeight.w600, fontSize: 12.5)),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _onRefresh,
          icon: const Icon(Icons.refresh_rounded, size: 15),
          style: OutlinedButton.styleFrom(
            foregroundColor: _SG.ink,
            side: const BorderSide(color: _SG.hairline),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
          label: Text(_t(l10n, 'common_refresh', 'Actualiser')),
        ),
      ]),
    );
  }

  void _showShareSheet(AppLocalizations l10n, dynamic post) {
    final link = 'https://thix.id/network/post/${post.id}';
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => EntGlass(
        radius: 22,
        alpha: 0.97,
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 12),
            Container(width: 34, height: 4, decoration: BoxDecoration(color: _SG.greyLight.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 8),
            ListTile(
              dense: true,
              leading: Container(padding: const EdgeInsets.all(7), decoration: const BoxDecoration(color: Color(0xFFF3F4F6), shape: BoxShape.circle), child: const Icon(Icons.link_rounded, color: _SG.ink, size: 18)),
              title: Text(_t(l10n, 'network_copy_link', 'Copier le lien'), style: const TextStyle(color: _SG.ink, fontWeight: FontWeight.w700, fontSize: 13.5)),
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: link));
                try { await ref.read(networkServiceProvider).sharePost('${post.id}'); } catch (e) { debugPrint('[Share] Error: $e'); }
                if (mounted) Navigator.pop(context);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: _SG.ink,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
                    content: Text(_t(l10n, 'network_link_copied', 'Lien copié')),
                  ));
                }
              },
            ),
            ListTile(
              dense: true,
              leading: Container(padding: const EdgeInsets.all(7), decoration: const BoxDecoration(color: Color(0xFFF3F4F6), shape: BoxShape.circle), child: const Icon(Icons.close_rounded, color: _SG.grey, size: 18)),
              title: Text(_t(l10n, 'common_close', 'Fermer'), style: const TextStyle(color: _SG.grey, fontSize: 13.5)),
              onTap: () => Navigator.pop(context),
            ),
            const SizedBox(height: 8),
          ]),
        ),
      ),
    );
  }

  // ─── BOTTOM NAV BAR AVEC NOMS SUR CHAQUE FONCTIONNALITÉ ────────────────────
  Widget _buildBottomNav(AppLocalizations l10n, String currentUserId, int unread) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            color: (isDark ? const Color(0xFF17181C) : Colors.white).withValues(alpha: isDark ? 0.90 : 0.94),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            border: Border(top: BorderSide(color: isDark ? Colors.white.withValues(alpha: 0.08) : _SG.hairline, width: 1)),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.08), blurRadius: 20, offset: const Offset(0, -4))],
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 64,
              child: Row(
                children: [
                  _NavTab(
                    icon: _activeNav == 0 ? Icons.home_rounded : Icons.home_outlined,
                    label: 'Accueil',
                    active: _activeNav == 0,
                    onTap: () {
                      setState(() => _activeNav = 0);
                      _scrollController.animateTo(0, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
                    },
                  ),
                  _NavTab(
                    icon: Icons.explore_outlined,
                    label: 'Découvrir',
                    active: _activeNav == 1,
                    onTap: () {
                      setState(() => _activeNav = 1);
                      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DiscoveryPage()));
                    },
                  ),
                  _NavTab(
                    icon: Icons.add_rounded,
                    label: 'Créer',
                    active: false,
                    isPrimary: true,
                    onTap: _openCreatePost,
                  ),
                  _NavTab(
                    icon: Icons.messenger_outline_rounded,
                    label: 'Messages',
                    active: _activeNav == 3,
                    badge: unread,
                    onTap: () {
                      setState(() => _activeNav = 3);
                      _openChat();
                    },
                  ),
                  _NavTab(
                    icon: Icons.person_outline_rounded,
                    label: 'Profil',
                    active: _activeNav == 4,
                    onTap: () {
                      setState(() => _activeNav = 4);
                      _safePush('/network/profile/$currentUserId');
                    },
                  ),
                ],
              ),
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
      if (p.id != widget.post.id && !list.any((x) => x.id == p.id)) list.add(p);
    }
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  void _go(int dir) {
    final posts = _merged();
    if (posts.length < 2) return;
    final idx = posts.indexWhere((p) => p.id == _currentId);
    final next = (idx + dir).clamp(0, posts.length - 1);
    if (next == idx) return;
    HapticFeedback.selectionClick();
    setState(() { _moveDir = dir; _shownId = posts[next].id; _dx = 0; });
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(userPostsProvider(widget.post.userId));
    final posts = _merged();
    final idx = posts.indexWhere((p) => p.id == _currentId);
    final safeIdx = idx < 0 ? 0 : idx;
    final shown = posts[safeIdx];

    return Stack(
      children: [
        GestureDetector(
          onHorizontalDragUpdate: (d) => setState(() => _dx = (_dx + d.delta.dx).clamp(-110.0, 110.0)),
          onHorizontalDragEnd: (d) {
            final v = d.velocity.pixelsPerSecond.dx;
            if (v < -320 || _dx < -46) _go(1);
            else if (v > 320 || _dx > 46) _go(-1);
            else setState(() => _dx = 0);
          },
          onHorizontalDragCancel: () => setState(() => _dx = 0),
          child: Transform.translate(
            offset: Offset(_dx * 0.25, 0),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, anim) {
                final dx = _moveDir >= 0 ? 1.0 : -1.0;
                return SlideTransition(
                  position: Tween<Offset>(begin: Offset(dx * 0.12, 0), end: Offset.zero).animate(anim),
                  child: FadeTransition(opacity: anim, child: child),
                );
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
            right: 6, top: 0, bottom: 0,
            child: Center(
              child: IgnorePointer(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: _dx != 0 || safeIdx != posts.indexWhere((p) => p.id == widget.post.id) ? 1 : 0.55,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                    decoration: BoxDecoration(color: _SG.ink.withValues(alpha: 0.78), borderRadius: BorderRadius.circular(10)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.chevron_left_rounded, size: 12, color: safeIdx > 0 ? Colors.white : Colors.white38),
                      Text('${safeIdx + 1}/${posts.length}', style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w800)),
                      Icon(Icons.chevron_right_rounded, size: 12, color: safeIdx < posts.length - 1 ? Colors.white : Colors.white38),
                    ]),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// COMPOSANTS PRIVÉS
// ════════════════════════════════════════════════════════════════════════════
class _HeaderBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool badgeDot;
  final int badgeCount;
  const _HeaderBtn({required this.icon, required this.onTap, this.badgeDot = false, this.badgeCount = 0});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () { HapticFeedback.selectionClick(); onTap(); },
      child: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF22242A) : const Color(0xFFF3F4F6),
          shape: BoxShape.circle,
          border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.06) : _SG.hairline),
        ),
        child: Stack(alignment: Alignment.center, children: [
          Icon(icon, size: 18, color: isDark ? Colors.white : _SG.ink),
          if (badgeCount > 0)
            Positioned(
              top: 5, right: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(color: _SG.live, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.white, width: 1.2)),
                child: Text(badgeCount > 9 ? '9+' : '$badgeCount', style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w900)),
              ),
            )
          else if (badgeDot)
            Positioned(
              top: 8, right: 9,
              child: Container(width: 7, height: 7, decoration: BoxDecoration(color: _SG.live, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.2))),
            ),
        ]),
      ),
    );
  }
}

class _MiniActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _MiniActionChip({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 30,
          decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(10)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: _SG.grey),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: _SG.grey),
                ),
              ),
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
  final bool isPrimary;
  final int badge;
  final VoidCallback onTap;
  const _NavTab({required this.icon, required this.label, required this.active, required this.onTap, this.badge = 0, this.isPrimary = false});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isPrimary) {
      return Expanded(
        child: GestureDetector(
          onTap: () { HapticFeedback.selectionClick(); onTap(); },
          behavior: HitTestBehavior.opaque,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 38, height: 34,
                decoration: BoxDecoration(color: _SG.ink, borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, size: 21, color: Colors.white),
              ),
              const SizedBox(height: 3),
              const Text('Créer', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _SG.ink)),
            ],
          ),
        ),
      );
    }

    final color = active ? _SG.ink : (isDark ? Colors.white60 : _SG.grey);
    return Expanded(
      child: GestureDetector(
        onTap: () { HapticFeedback.selectionClick(); onTap(); },
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(clipBehavior: Clip.none, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: active ? const Color(0xFFF3F4F6) : Colors.transparent,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              if (badge > 0)
                Positioned(
                  top: -2, right: 2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(color: _SG.live, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.white, width: 1.2)),
                    child: Text(badge > 9 ? '9+' : '$badge', style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w900)),
                  ),
                ),
            ]),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: active ? FontWeight.w900 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Shimmer extends StatefulWidget {
  final Widget child;
  const _Shimmer({required this.child});
  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            final slide = Tween<double>(begin: -1.2, end: 2.2).transform(_c.value);
            return LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: isDark
                  ? const [Color(0xFF17181C), Color(0xFF232428), Color(0xFF17181C)]
                  : const [Color(0xFFF3F4F6), Colors.white, Color(0xFFF3F4F6)],
              stops: [slide - 0.25, slide, slide + 0.25],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
