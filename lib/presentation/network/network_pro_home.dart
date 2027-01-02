// lib/presentation/network/network_pro_home.dart
// ─────────────────────────────────────────────────────────────────────────────
// THIX HUB — Home sociale : blanc, verre dépoli, texte noir / gris.
// ✅ Badges rouges temps réel : Alertes (notifications), Messages (chat), Services (nouveaux)
// ✅ Strip météo/heure/date/ville DYNAMIQUE (GPS/IP/ville saved, Open-Meteo)
// ✅ Bandes personnes : amis (RPC + fallback) + talents
// ✅ Bandes APIs externes : matchs, devises, séismes, éphéméride, NASA, médias, recettes
// ✅ Bandes opportunités B2B : appels d'offres, subventions, marchés publics
// ✅ v2 : reshuffle au refresh/onglet/radar + densité réglable + SOS appui-long Services
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
import 'providers/people_suggestions_providers.dart';
// ✅ Providers consolidés : APIs externes + B2B + services (wallet, authorities, thidia, vault)
import 'providers/hub_providers.dart' as hub;
import 'widgets/create_post_dialog.dart';
import 'widgets/create_story_dialog.dart';
import 'widgets/post_card.dart';
import 'widgets/story_viewer.dart';
import 'widgets/audio_spaces_strip.dart';
import 'widgets/mix/smart_mix_sliver.dart';
import 'widgets/mix/language_sheet.dart';
import 'widgets/mix/unified_search_sheet.dart';
import 'widgets/mix/weather_location_sheet.dart';
import 'widgets/mix/mix_bands.dart' show mixWeatherInfo;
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

// ✅ Compteur de notifications non lues (badge rouge « Alertes »).
final unreadNotificationsProvider = StreamProvider.autoDispose<int>((ref) async* {
  final supa = Supabase.instance.client;
  final uid = supa.auth.currentUser?.id ?? '';
  if (uid.isEmpty) { yield 0; return; }
  try {
    yield await ref.read(networkServiceProvider).getUnreadNotificationsCount();
  } catch (_) {
    yield 0;
  }
  try {
    await for (final rows in supa
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', uid)
        .limit(200)) {
      yield rows.where((r) => r['is_read'] != true).length;
    }
  } catch (e) {
    debugPrint('[NotifBadge] stream unavailable: $e');
  }
});

// ✅ Badge « Services » : nombre de services jamais ouverts.
final servicesBadgeProvider = FutureProvider.autoDispose<int>((ref) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getInt('hub_services_seen_v1') ?? 0;
    return (_kThixApps.length - seen).clamp(0, 99);
  } catch (_) {
    return 0;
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
  bool _gpsBusy = false;
  Timer? _scrollDebounce;
  Timer? _suggestionTimer;
  int _suggestionRefreshCount = 0;
  static const int _maxSuggestions = 100;
  static const int _maxSuggestionRefreshes = 10;

  late final Stream<DateTime> _clock =
      Stream<DateTime>.periodic(const Duration(seconds: 30), (_) => DateTime.now());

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
    super.dispose();
  }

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
  // ✅ v2 — restaure la densité de cartes choisie par l'utilisateur.
  Future<void> _init() async {
    SharedPreferences.getInstance().then((p) {
      final d = p.getDouble('mix_density_v1');
      if (d != null && mounted) {
        ref.read(mixDensityProvider.notifier).state = d.clamp(0.25, 0.85).toDouble();
      }
    });
    final now = DateTime.now();
    final needsRefresh = _lastRefreshTime == null || now.difference(_lastRefreshTime!) > _refreshCooldown;
    await ref.read(feedProvider.notifier).loadFeed(feedType: ref.read(_feedTypeProvider), force: needsRefresh);
    if (!mounted) return;
    if (needsRefresh) _lastRefreshTime = now;
    await Future.wait([_loadStories(), _loadSuggestions()]);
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

  // ✅ v2 — le radar remélange aussi les cartes du feed.
  Future<void> _scanRadar() async {
    if (_scanning) return;
    HapticFeedback.mediumImpact();
    setState(() => _scanning = true);
    ref.read(_suggestionsProvider.notifier).state = [];
    ref.read(mixReshuffleProvider.notifier).state++; // 🎲
    ref.invalidate(talentSuggestionsProvider);
    ref.invalidate(friendSuggestionsProvider);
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

  // ✅ v2 — reshuffle complet + refetch des cartes APIs au pull-to-refresh.
  Future<void> _onRefresh() async {
    HapticFeedback.mediumImpact();
    await ref.read(feedProvider.notifier).loadFeed(feedType: ref.read(_feedTypeProvider), force: true);
    if (!mounted) return;
    _lastRefreshTime = DateTime.now();
    await Future.wait([_loadStories(), _loadSuggestions()]);
    if (!mounted) return;

    // 🎲 Nouveau mélange : placement + variantes + refetch des cartes APIs.
    ref.read(mixReshuffleProvider.notifier).state++;

    // Providers existants
    ref.invalidate(activeLiveSessionsProvider);
    ref.invalidate(hubMixSourcesProvider);
    ref.invalidate(weatherProvider);
    ref.invalidate(discoveryFeedQueueProvider);
    ref.invalidate(discoverySectionProvider);
    ref.invalidate(talentSuggestionsProvider);
    ref.invalidate(friendSuggestionsProvider);
    ref.invalidate(unreadNotificationsProvider);

    // Providers APIs externes (via hub_providers)
    ref.invalidate(hub.hubExternalSnapshotProvider);
    ref.invalidate(hub.hubMatchesProvider);
    ref.invalidate(hub.hubEarthquakesProvider);
    ref.invalidate(hub.hubEphemerisProvider);
    ref.invalidate(hub.hubNasaApodProvider);
    ref.invalidate(hub.hubTrendingMediaProvider);
    ref.invalidate(hub.hubRecipeProvider);
    ref.invalidate(hub.hubExchangeProvider('USD'));
    ref.invalidate(hub.hubUserLocationProvider);

    // Providers B2B (via hub_providers)
    ref.invalidate(hub.hubUrgentOpportunitiesProvider);
    ref.invalidate(hub.hubOpportunitiesProvider);
  }

  // ✅ v2 — remélange à chaque changement d'onglet.
  void _selectFeed(String key) {
    if (ref.read(_feedTypeProvider) == key) {
      _scrollToTop();
      return;
    }
    HapticFeedback.selectionClick();
    ref.read(_feedTypeProvider.notifier).state = key;
    ref.read(mixReshuffleProvider.notifier).state++; // 🎲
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

  Future<void> _markServicesSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('hub_services_seen_v1', _kThixApps.length);
    } catch (_) {}
    if (mounted) ref.invalidate(servicesBadgeProvider);
  }

  Future<void> _useGps() async {
    if (_gpsBusy) return;
    HapticFeedback.selectionClick();
    setState(() => _gpsBusy = true);
    final ok = await ref.read(weatherLocationProvider.notifier).useGps();
    if (!mounted) return;
    setState(() => _gpsBusy = false);
    if (ok) {
      ref.invalidate(weatherProvider);
    } else {
      _toast('GPS indisponible — touchez la ville pour la choisir');
    }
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

  Future<void> _openNotifications() async {
    try {
      await context.push('/network/notifications');
    } catch (e) {
      debugPrint('[Nav] Push error: $e');
    }
    if (mounted) ref.invalidate(unreadNotificationsProvider);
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
    _markServicesSeen();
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

  // ✅ v2 — « Remélanger les cartes » + slider de densité persisté.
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
          for (final e in tabs.entries)
            _tile(ctx, e.value.$1, e.value.$2, () => ref.read(mixFilterProvider.notifier).state = e.key, selected: current == e.key),
          Divider(color: _Ui.line(ctx)),
          _tile(ctx, Icons.chrome_reader_mode_outlined, 'Mode lecture', () => ref.read(_focusModeProvider.notifier).state = !focus, selected: focus),
          // 🎲 Nouveau mélange immédiat (placement + variantes des cartes).
          _tile(ctx, Icons.shuffle_rounded, 'Remélanger les cartes', () => ref.read(mixReshuffleProvider.notifier).state++),
          // 🎚️ Densité : fréquence des cartes entre les publications (persistée).
          Consumer(builder: (c, r, _) {
            final d = r.watch(mixDensityProvider);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(Icons.auto_awesome_motion_rounded, size: 21, color: _Ui.text(c)),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Densité des cartes', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: _Ui.text(c)))),
                  Text('≈ 1 carte / ${(1 / d).round()} posts', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _Ui.grey(c))),
                ]),
                Slider(
                  value: d, min: 0.25, max: 0.85, divisions: 12,
                  activeColor: _Ui.text(c), inactiveColor: _Ui.line(c),
                  onChanged: (v) {
                    r.read(mixDensityProvider.notifier).state = v;
                    SharedPreferences.getInstance().then((p) => p.setDouble('mix_density_v1', v));
                  },
                ),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Rares', style: TextStyle(fontSize: 10, color: _Ui.grey(c))),
                  Text('Fréquentes', style: TextStyle(fontSize: 10, color: _Ui.grey(c))),
                ]),
              ]),
            );
          }),
          Divider(color: _Ui.line(ctx)),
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
    final unreadNotifs = ref.watch(unreadNotificationsProvider).valueOrNull ?? 0;
    final servicesNew = ref.watch(servicesBadgeProvider).valueOrNull ?? 0;
    final barsVisible = ref.watch(_navVisibleProvider);
    final focus = ref.watch(_focusModeProvider);
    ref.watch(savedItemsProvider);
    final suggestions = ref.watch(_suggestionsProvider).where((s) => !_dismissed.contains('${s.id}')).toList();

    final friends = <NetworkConnection>[
      ...suggestions.whereType<NetworkConnection>(),
      ...(ref.watch(friendSuggestionsProvider).valueOrNull ?? const <NetworkConnection>[]),
    ].fold<List<NetworkConnection>>([], (acc, u) {
      if (!acc.any((x) => x.id == u.id)) acc.add(u);
      return acc;
    });
    final talents = (ref.watch(talentSuggestionsProvider).valueOrNull ?? const <NetworkConnection>[])
        .where((t) => !_dismissed.contains(t.id))
        .toList();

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
                    suggestions: focus ? <NetworkConnection>[] : friends,
                    talents: focus ? const <NetworkConnection>[] : talents,
                    friends: focus ? const <NetworkConnection>[] : friends,
                    onDismissPeople: (id) => setState(() => _dismissed.add(id)),
                    peopleSeeAllRoute: '/network/discover',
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
          Positioned(top: 0, left: 0, right: 0, child: _buildHeader(l10n, barsVisible)),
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
              child: _buildBottomNav(l10n, currentUser.id, unreadChats, unreadNotifs, servicesNew),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildHeader(AppLocalizations l10n, bool expanded) {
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
                        Container(height: 2.5, width: 34, color: feedType == e.key ? _Ui.text(context) : Colors.transparent),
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

  Widget _buildComposer(AppLocalizations l10n, String? avatarUrl, String userId) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: _Ui.line(context)))),
      child: Row(children: [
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
          onTap: _openCreateAudioSpace,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(border: Border.all(color: _Ui.line(context)), borderRadius: BorderRadius.circular(Ent.rPill)),
            child: Row(children: [
              Icon(Icons.mic_rounded, size: 16, color: _Ui.text(context)),
              const SizedBox(width: 4),
              Text('Space', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _Ui.text(context))),
            ]),
          ),
        ),
      ]),
    );
  }

  Color _wxColor(int code) {
    if (code == 0) return const Color(0xFFF59E0B);
    if (code <= 3) return const Color(0xFF64748B);
    if (code <= 48) return const Color(0xFF94A3B8);
    if (code <= 67) return const Color(0xFF3B82F6);
    if (code <= 77) return const Color(0xFF60A5FA);
    if (code <= 82) return const Color(0xFF3B82F6);
    return _Ui.live;
  }

  Widget _clockBlock() {
    const jours = ['Lun.', 'Mar.', 'Mer.', 'Jeu.', 'Ven.', 'Sam.', 'Dim.'];
    const mois = ['Janv.', 'Févr.', 'Mars', 'Avr.', 'Mai', 'Juin', 'Juil.', 'Août', 'Sept.', 'Oct.', 'Nov.', 'Déc.'];
    String two(int v) => v.toString().padLeft(2, '0');
    return StreamBuilder<DateTime>(
      stream: _clock,
      initialData: DateTime.now(),
      builder: (c, snap) {
        final now = snap.data ?? DateTime.now();
        return Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${two(now.hour)}:${two(now.minute)}',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: _Ui.text(c), height: 1.15)),
          Text('${jours[now.weekday - 1]} ${now.day} ${mois[now.month - 1]}',
              style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: _Ui.grey(c), height: 1.15)),
        ]);
      },
    );
  }

  Widget _buildHubStrip(int lives, bool focus) {
    final spot = ref.watch(weatherLocationProvider).valueOrNull;
    final wxAsync = ref.watch(weatherProvider);
    final wx = wxAsync.valueOrNull;
    final cur = wx != null ? Map<String, dynamic>.from(wx['current'] as Map? ?? const {}) : const <String, dynamic>{};
    final daily = wx != null ? Map<String, dynamic>.from(wx['daily'] as Map? ?? const {}) : const <String, dynamic>{};
    final temp = (cur['temperature_2m'] as num?)?.round();
    final code = (cur['weather_code'] as num?)?.toInt() ?? 0;
    final w = mixWeatherInfo(code);
    final tmaxList = (daily['temperature_2m_max'] as List? ?? const []);
    final tminList = (daily['temperature_2m_min'] as List? ?? const []);
    final tmax = tmaxList.isNotEmpty ? (tmaxList[0] as num).round() : null;
    final tmin = tminList.isNotEmpty ? (tminList[0] as num).round() : null;
    final isGps = spot?.source == WeatherLocSource.gps;
    final hasError = wxAsync.hasError;

    final String subtitle;
    if (spot == null) {
      subtitle = 'Détection de la position…';
    } else if (hasError) {
      subtitle = 'Météo indisponible · toucher pour réessayer';
    } else if (wx == null) {
      subtitle = spot.sourceLabel;
    } else {
      subtitle = '${w.label}${tmin != null && tmax != null ? ' · $tmin°/$tmax°' : ''}';
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                if (hasError) {
                  ref.invalidate(weatherProvider);
                } else {
                  showWeatherLocationSheet(context);
                }
              },
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: _Ui.soft(context),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(children: [
                  if (spot == null || (wx == null && !hasError))
                    SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2, color: _Ui.grey(context)))
                  else
                    Icon(hasError ? Icons.cloud_off_rounded : w.icon, size: 17, color: hasError ? _Ui.grey(context) : _wxColor(code)),
                  const SizedBox(width: 6),
                  Text(temp != null ? '$temp°' : '—°',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: _Ui.text(context))),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Flexible(
                          child: Text(spot?.city ?? 'Localisation…',
                              maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: _Ui.text(context), height: 1.15)),
                        ),
                        if (isGps)
                          Padding(padding: const EdgeInsets.only(left: 3),
                            child: Icon(Icons.gps_fixed_rounded, size: 9, color: _Ui.text(context))),
                      ]),
                      Text(subtitle,
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: _Ui.grey(context), height: 1.15)),
                    ]),
                  ),
                  const SizedBox(width: 7),
                  _clockBlock(),
                  const SizedBox(width: 7),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _useGps,
                    child: Tooltip(
                      message: spot?.sourceLabel ?? 'Position',
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: Center(
                          child: _gpsBusy
                              ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: _Ui.text(context)))
                              : Icon(Icons.my_location_rounded, size: 16, color: isGps ? _Ui.text(context) : _Ui.grey(context)),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _openCreateAudioSpace,
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: lives > 0 ? _Ui.live.withValues(alpha: 0.10) : _Ui.soft(context),
                borderRadius: BorderRadius.circular(20),
                border: lives > 0 ? Border.all(color: _Ui.live.withValues(alpha: 0.35)) : null,
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 7, height: 7,
                  decoration: BoxDecoration(
                    color: lives > 0 ? _Ui.live : _Ui.grey(context),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '$lives Live',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: lives > 0 ? _Ui.live : _Ui.text(context),
                  ),
                ),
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
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: focus ? _Ui.text(context) : _Ui.soft(context),
                shape: BoxShape.circle,
              ),
              child: Icon(
                focus ? Icons.visibility_rounded : Icons.visibility_outlined,
                size: 18,
                color: focus ? _Ui.bg(context) : _Ui.text(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRadar(AppLocalizations l10n, List<dynamic> suggestions, Set<String> liveHostIds) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: _Ui.line(context)))),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(children: [
            Icon(Icons.radar_rounded, size: 20, color: _Ui.text(context)),
            const SizedBox(width: 8),
            Expanded(child: Text('THIX Radar', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: _Ui.text(context)))),
            GestureDetector(
              onTap: _scanRadar,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(color: _Ui.text(context), borderRadius: BorderRadius.circular(Ent.rPill)),
                child: _scanning
                    ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: _Ui.bg(context)))
                    : Text(_t(l10n, 'nyika_radar_activate', 'Activer'), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: _Ui.bg(context))),
              ),
            ),
          ]),
        ),
        if (suggestions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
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
      ]),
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

  // ✅ v2 — appui-long sur « Services » = THIX SOS direct.
  Widget _buildBottomNav(AppLocalizations l10n, String userId, int unread, int unreadNotifs, int servicesNew) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          decoration: BoxDecoration(color: _Ui.bg(context).withValues(alpha: 0.82), border: Border(top: BorderSide(color: _Ui.line(context)))),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 60,
              child: Row(children: [
                _NavTab(icon: Icons.home_rounded, label: _t(l10n, 'network_nav_home', 'Accueil'), active: true, onTap: _onHomeTap),
                _NavTab(icon: Icons.apps_rounded, label: 'Services', badge: servicesNew, onTap: () => _openAppsSheet(l10n, userId), onLongPress: () => _safePush('/thix-sos')), // 🆘
                _NavTab(icon: Icons.add_box_outlined, label: 'Publier', onTap: _openCreatePost, onLongPress: _openQuickCreate),
                _NavTab(icon: Icons.chat_bubble_outline_rounded, label: _t(l10n, 'network_nav_messages', 'Messages'), badge: unread, onTap: () => context.go('/chat')),
                _NavTab(icon: Icons.notifications_none_rounded, label: 'Alertes', badge: unreadNotifs, onTap: _openNotifications),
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
                  child: Container(width: 20, height: 20, decoration: BoxDecoration(color: _Ui.text(context), shape: BoxShape.circle, border: Border.all(color: _Ui.bg(context), width: 2)), child: Icon(Icons.add_rounded, size: 12, color: _Ui.bg(context))),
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
    final color = active ? _Ui.text(context) : _Ui.grey(context);
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        onLongPress: onLongPress,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Badge(
            isLabelVisible: badge > 0,
            backgroundColor: _Ui.live,
            textColor: Colors.white,
            label: Text(badge > 9 ? '9+' : '$badge',
                style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800)),
            child: Icon(icon, size: 23, color: color),
          ),
          const SizedBox(height: 3),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9.5, fontWeight: active ? FontWeight.w800 : FontWeight.w600, color: color)),
        ]),
      ),
    );
  }
}
