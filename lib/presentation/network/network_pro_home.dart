// lib/presentation/network/network_pro_home.dart
// ─────────────────────────────────────────────────────────────────────────────
// THIX HUB — Home « Fusion Premium » VERTE (vert NYIKA + noir)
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
import 'package:thix_id/features/network/data/network_service_provider.dart';
import 'package:thix_id/features/network/presentation/providers/feed_provider.dart';
import 'package:thix_id/features/network/presentation/providers/user_profile_providers.dart';
import 'package:thix_id/features/auth/presentation/providers/auth_controller.dart';
import 'package:thix_id/presentation/chat/providers/presence_provider.dart';
import 'package:thix_id/presentation/chat/providers/chat_list_provider.dart';
import 'package:thix_id/l10n/app_localizations.dart';
import 'package:thix_id/l10n/locale_controller.dart';
import 'package:thix_id/widgets/language_sheet.dart';

import 'widgets/create_post_dialog.dart';
import 'widgets/create_story_dialog.dart';
import 'widgets/post_card.dart';
import 'widgets/post_card_parts.dart';
import 'widgets/story_viewer.dart';
import 'widgets/audio_spaces_strip.dart';

import 'package:thix_id/presentation/network/live/create_audio_space_sheet.dart';

// ════════════════════════════════════════════════════════════════════════════
// DESIGN TOKENS
// ════════════════════════════════════════════════════════════════════════════
class Ent {
  Ent._();

  static const Color green = Color(0xFF16A34A);
  static const Color greenDeep = Color(0xFF15803D);
  static const Color greenSoft = Color(0xFF4ADE80);
  static const Color greenPale = Color(0xFFDCFCE7);

  static const Color ink = Color(0xFF0A0A0B);
  static const Color inkSoft = Color(0xFF1F2023);
  static const Color zinc = Color(0xFF6B7280);
  static const Color zincLight = Color(0xFF9CA3AF);
  static const Color mist = Color(0xFFE5E7EB);

  static const Color live = Color(0xFFE5484D);
  static const Color success = green;

  static const Color gold = green;
  static const Color goldDeep = greenDeep;
  static const Color blue = green;
  static const Color blueDeep = greenDeep;

  static const Color rose = Color(0xFFFBE9EC);
  static const Color mint = Color(0xFFE5F6EB);
  static const Color amber = Color(0xFFFDF3E0);
  static const Color lilas = Color(0xFFF3E8FF);
  static const Color sky = Color(0xFFDBEAFE);
  static const Color peach = Color(0xFFFFEDD5);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [Color(0xFF22C55E), greenDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const double rSm = 10, rMd = 14, rLg = 16, rXl = 20, rPill = 28;
  static const double s1 = 4, s2 = 8, s3 = 12, s4 = 16, s5 = 24, s6 = 32;
  static const double hitMin = 36;

  static List<BoxShadow> shadow(
    Color base, {
    double a = 0.05,
    double blur = 12,
    double y = 3,
  }) =>
      [
        BoxShadow(
          color: base.withValues(alpha: a),
          blurRadius: blur,
          offset: Offset(0, y),
        )
      ];

  static Color surface(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark
          ? const Color(0xFF0E0F11)
          : const Color(0xFFF4F8F5);
  static Color card(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark
          ? const Color(0xFF17181C)
          : Colors.white;
  static Color textMain(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark
          ? const Color(0xFFF5F6F7)
          : ink;
  static Color textSecondary(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? zincLight : zinc;
  static Color hairline(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark
          ? Colors.white.withValues(alpha: 0.07)
          : const Color(0xFFE7E9EE);

  static const Gradient storyRing = LinearGradient(
    colors: [Color(0xFF22C55E), greenSoft, greenDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

String _t(
  AppLocalizations l10n,
  String key,
  String fb, {
  List<String>? args,
}) {
  final v = l10n.t(key, args: args);
  return (v.isEmpty || v == key) ? fb : v;
}

// ════════════════════════════════════════════════════════════════════════════
// CATALOGUE APPS THIX
// ════════════════════════════════════════════════════════════════════════════
class _ThixApp {
  final IconData icon;
  final String label;
  final String route;
  final Color bg;
  final Color fg;
  const _ThixApp(this.icon, this.label, this.route, this.bg, this.fg);
}

const List<_ThixApp> _kThixApps = <_ThixApp>[
  _ThixApp(Icons.people_alt_rounded, 'THIX Pro', '/network', Ent.greenPale,
      Color(0xFF15803D)),
  _ThixApp(Icons.chat_bubble_rounded, 'THIX Chat', '/chat', Ent.mint,
      Color(0xFF15803D)),
  _ThixApp(Icons.play_circle_rounded, 'Thidia', '/thix-media', Ent.rose,
      Color(0xFFB42318)),
  _ThixApp(Icons.emergency_rounded, 'THIX SOS', '/thix-sos', Ent.rose,
      Color(0xFFDC2626)),
  _ThixApp(Icons.storefront_rounded, 'Market', '/market', Ent.amber,
      Color(0xFFB54708)),
  _ThixApp(Icons.event_rounded, 'Events', '/thix-event', Ent.sky,
      Color(0xFF1D4ED8)),
  _ThixApp(Icons.memory_rounded, 'SONA SI', '/thix-ia', Ent.lilas,
      Color(0xFF7C3AED)),
  _ThixApp(Icons.school_rounded, 'Learning', '/education', Ent.greenPale,
      Color(0xFF3538CD)),
  _ThixApp(Icons.newspaper_rounded, 'News', '/thix-info', Ent.mint,
      Color(0xFF15803D)),
  _ThixApp(Icons.work_outline_rounded, 'Opps', '/opportunities', Ent.amber,
      Color(0xFFB54708)),
  _ThixApp(Icons.calendar_month_rounded, 'Booking', '/reservation', Ent.sky,
      Color(0xFF1D4ED8)),
  _ThixApp(Icons.flag_rounded, 'Country', '/mon-pays', Ent.mint,
      Color(0xFF15803D)),
  _ThixApp(Icons.account_balance_wallet_rounded, 'Wallet', '/thix-money',
      Ent.amber, Color(0xFFB54708)),
  _ThixApp(Icons.favorite_rounded, 'Health', '/thix-sante', Ent.rose,
      Color(0xFFDC2626)),
  _ThixApp(Icons.folder_rounded, 'THIX Doc', '/vault', Ent.sky,
      Color(0xFF3538CD)),
  _ThixApp(Icons.qr_code_scanner_rounded, 'Scan QR', '/scanner_activation',
      Ent.lilas, Color(0xFF7C3AED)),
  _ThixApp(Icons.ring_volume_rounded, 'THIX WED', '/thix-weeding', Ent.rose,
      Color(0xFFB42318)),
  _ThixApp(Icons.verified_rounded, 'Certification', '/certification',
      Ent.amber, Color(0xFFB54708)),
];

// ════════════════════════════════════════════════════════════════════════════
// PROVIDERS
// ════════════════════════════════════════════════════════════════════════════
final _storiesProvider = StateProvider<List<NetworkStory>>((ref) => []);
final _loadingStoriesProvider = StateProvider<bool>((ref) => true);
final _feedTypeProvider = StateProvider<String>((ref) => 'foryou');
final _suggestionsProvider = StateProvider<List<dynamic>>((ref) => []);
final _navVisibleProvider = StateProvider<bool>((ref) => true);

final _trendingHashtagsProvider = StateProvider<List<String>>((ref) => [
      'Innovation',
      'Tech',
      'Business',
      'Startup',
      'Digital',
      'Africa',
      'Success'
    ]);
final _flashNewsProvider =
    StateProvider<List<Map<String, dynamic>>>((ref) => []);
final _eventsProvider =
    StateProvider<List<Map<String, dynamic>>>((ref) => []);
final _opportunitiesProvider =
    StateProvider<List<Map<String, dynamic>>>((ref) => []);
final _marketDealsProvider =
    StateProvider<List<Map<String, dynamic>>>((ref) => []);
final _groupsProvider =
    StateProvider<List<Map<String, dynamic>>>((ref) => []);
final _birthdaysProvider =
    StateProvider<List<Map<String, dynamic>>>((ref) => []);
final _mentorsProvider =
    StateProvider<List<Map<String, dynamic>>>((ref) => []);

final activeLiveSessionsProvider =
    StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) async* {
  try {
    await for (final rows in Supabase.instance.client
        .from('live_sessions')
        .stream(primaryKey: ['id'])
        .eq('status', 'live')
        .limit(10)) {
      yield rows;
    }
  } catch (e) {
    debugPrint('[LiveSessions] stream unavailable: $e');
    yield const <Map<String, dynamic>>[];
  }
});

// ════════════════════════════════════════════════════════════════════════════
// VERRE DÉPOLI
// ════════════════════════════════════════════════════════════════════════════
class EntGlass extends StatelessWidget {
  final Widget child;
  final double radius;
  final double alpha;
  final double blur;
  final EdgeInsetsGeometry? padding;
  final Color? tint;

  const EntGlass({
    super.key,
    required this.child,
    this.radius = Ent.rLg,
    this.alpha = 0.72,
    this.blur = 14,
    this.padding,
    this.tint,
  });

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
            color: (tint ?? (isDark ? Ent.inkSoft : Colors.white))
                .withValues(alpha: isDark ? min(alpha, 0.85) : alpha),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.white.withValues(alpha: 0.9),
              width: 1,
            ),
            boxShadow: Ent.shadow(Ent.ink, a: isDark ? 0.30 : 0.06),
          ),
          child: child,
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// AVATAR
// ════════════════════════════════════════════════════════════════════════════
class EntAvatar extends StatelessWidget {
  final double size;
  final String? imageUrl;
  final bool isLive;
  final bool showRing;
  final bool ringSeen;

  const EntAvatar({
    super.key,
    required this.size,
    this.imageUrl,
    this.isLive = false,
    this.showRing = false,
    this.ringSeen = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ringColor = isDark ? Colors.white.withValues(alpha: 0.14) : Ent.mist;

    Widget avatar = Container(
      width: size,
      height: size,
      padding: showRing ? const EdgeInsets.all(2) : EdgeInsets.zero,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: (showRing && !ringSeen && !isLive) ? Ent.storyRing : null,
        color: (showRing && !ringSeen && !isLive) ? null : ringColor,
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: isLive ? Ent.live : (isDark ? Ent.inkSoft : Colors.white),
            width: 1.6,
          ),
        ),
        child: ClipOval(
          child: (imageUrl != null && imageUrl!.isNotEmpty)
              ? CachedNetworkImage(
                  imageUrl: imageUrl!,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(color: Ent.surface(context)),
                  errorWidget: (_, __, ___) => Icon(
                    Icons.person_rounded,
                    size: size * 0.45,
                    color: Ent.zincLight,
                  ),
                )
              : Container(
                  color: Ent.surface(context),
                  child: Icon(
                    Icons.person_rounded,
                    size: size * 0.45,
                    color: Ent.zincLight,
                  ),
                ),
        ),
      ),
    );

    if (isLive) {
      return Container(
        padding: const EdgeInsets.all(2),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: [Ent.live, Color(0xFFB91C1C)]),
        ),
        child: avatar,
      );
    }
    return avatar;
  }
}

/// Carte story rectangle haut
class EntStoryCard extends StatelessWidget {
  final bool isMe;
  final bool hasStory;
  final bool isLive;
  final String name;
  final String? coverUrl;
  final String? avatarUrl;
  final VoidCallback onTap;
  final VoidCallback? onAdd;

  const EntStoryCard({
    super.key,
    required this.isMe,
    required this.hasStory,
    this.isLive = false,
    required this.name,
    this.coverUrl,
    this.avatarUrl,
    required this.onTap,
    this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final bg = (coverUrl != null && coverUrl!.isNotEmpty)
        ? coverUrl
        : (avatarUrl != null && avatarUrl!.isNotEmpty ? avatarUrl : null);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 104,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Ent.rMd),
          boxShadow:
              Ent.shadow(Ent.ink, a: isDark ? 0.35 : 0.10, blur: 10, y: 3),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Ent.rMd),
                child: bg != null
                    ? CachedNetworkImage(
                        imageUrl: bg,
                        fit: BoxFit.cover,
                        placeholder: (_) =>
                            Container(color: Ent.surface(context)),
                        errorWidget: (_, __, ___) =>
                            Container(color: Ent.surface(context)),
                      )
                    : Container(color: Ent.surface(context)),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(Ent.rMd),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Ent.ink.withValues(alpha: 0.72),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: Ent.s2,
              left: Ent.s2,
              child: EntAvatar(
                size: 30,
                imageUrl: avatarUrl,
                isLive: isLive,
                showRing: !isMe && !isLive,
              ),
            ),
            if (isMe)
              Positioned(
                top: 24,
                left: 24,
                child: GestureDetector(
                  onTap: onAdd,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Ent.green,
                      border: Border.all(color: Colors.white, width: 1.6),
                    ),
                    child: const Icon(Icons.add_rounded,
                        size: 12, color: Colors.white),
                  ),
                ),
              ),
            Positioned(
              bottom: Ent.s2 + 2,
              left: Ent.s2 + 2,
              right: Ent.s2 + 2,
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ThixPolicy.captionStyle.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 11.5,
                  shadows: const [Shadow(color: Colors.black45, blurRadius: 4)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// LOGO THIX
// ════════════════════════════════════════════════════════════════════════════
class _ThixLogo extends StatelessWidget {
  final double size;
  const _ThixLogo({this.size = 38});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: Ent.brandGradient,
        borderRadius: BorderRadius.circular(size * 0.32),
        boxShadow: Ent.shadow(Ent.greenDeep, a: 0.35, blur: 10, y: 3),
      ),
      child: Stack(
        children: [
          Center(
            child: Text(
              'T',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: size * 0.54,
                height: 1,
              ),
            ),
          ),
          Positioned(
            top: size * 0.16,
            right: size * 0.16,
            child: Container(
              width: size * 0.14,
              height: size * 0.14,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// RADAR ART
// ════════════════════════════════════════════════════════════════════════════
class _RadarArt extends StatelessWidget {
  final double size;
  final Color color;
  const _RadarArt({this.size = 68, this.color = Colors.white});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _RadarPainter(color)),
    );
  }
}

class _RadarPainter extends CustomPainter {
  final Color color;
  _RadarPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    final c = size.center(Offset.zero);
    for (final f in [0.48, 0.32, 0.16]) {
      canvas.drawCircle(c, size.width * f, stroke);
    }
    final needle = Paint()
      ..color = color
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        c, c + Offset(size.width * 0.34, -size.width * 0.34), needle);
    final dot = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
        c + Offset(-size.width * 0.22, size.width * 0.16), 4.0, dot);
    canvas.drawCircle(
        c + Offset(size.width * 0.16, size.width * 0.30), 4.0, dot);
    canvas.drawCircle(
        c + Offset(size.width * 0.34, -size.width * 0.34), 4.4, dot);
  }

  @override
  bool shouldRepaint(covariant _RadarPainter old) => old.color != color;
}

// ════════════════════════════════════════════════════════════════════════════
// PAGE
// ════════════════════════════════════════════════════════════════════════════
class NetworkProHome extends ConsumerStatefulWidget {
  const NetworkProHome({super.key});

  @override
  ConsumerState<NetworkProHome> createState() => _NetworkProHomeState();
}

class _NetworkProHomeState extends ConsumerState<NetworkProHome>
    with AutomaticKeepAliveClientMixin {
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
          notifier.loadMore().whenComplete(() {
            if (mounted) _isLoadingMore = false;
          });
        }
      }
      final dir = pos.userScrollDirection;
      final bars = ref.read(_navVisibleProvider.notifier);
      if (dir == ScrollDirection.reverse) {
        if (bars.state) bars.state = false;
      } else if (dir == ScrollDirection.forward) {
        if (!bars.state) bars.state = true;
      }
    });

    _navStopTimer?.cancel();
    _navStopTimer = Timer(const Duration(milliseconds: 250), () {
      if (mounted) {
        final bars = ref.read(_navVisibleProvider.notifier);
        if (!bars.state) bars.state = true;
      }
    });
  }

  Future<void> _init() async {
    final now = DateTime.now();
    final needsRefresh = _lastRefreshTime == null ||
        now.difference(_lastRefreshTime!) > _refreshCooldown;
    final feedType = ref.read(_feedTypeProvider);
    await ref
        .read(feedProvider.notifier)
        .loadFeed(feedType: feedType, force: needsRefresh);
    if (needsRefresh) _lastRefreshTime = now;
    await Future.wait([
      _loadStories(),
      _loadSuggestions(),
      _loadFlashNews(),
      _loadEvents(),
      _loadOpportunities(),
      _loadMarketDeals(),
      _loadGroups(),
      _loadBirthdays(),
      _loadMentors(),
    ]);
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
      final data = await ref
          .read(networkServiceProvider)
          .getSuggestedConnections(limit: 30);
      final current = ref.read(_suggestionsProvider);
      final merged = [...current, ...data].take(_maxSuggestions).toList();
      ref.read(_suggestionsProvider.notifier).state = merged;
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

  Future<void> _loadFlashNews() async {
    ref.read(_flashNewsProvider.notifier).state = [
      {
        'id': '1',
        'title': "L'IA transforme l'Afrique",
        'excerpt':
            "Découvrez comment l'intelligence artificielle révolutionne...",
        'image': 'https://via.placeholder.com/400x200',
        'category': 'Tech',
        'time': 'Il y a 2h'
      },
      {
        'id': '2',
        'title': 'Nouveau record économique',
        'excerpt': 'Le PIB africain atteint des sommets historiques...',
        'image': 'https://via.placeholder.com/400x200',
        'category': 'Économie',
        'time': 'Il y a 4h'
      },
    ];
  }

  Future<void> _loadEvents() async {
    ref.read(_eventsProvider.notifier).state = [
      {
        'id': '1',
        'title': 'Conférence Tech Africa 2026',
        'date': '15 Jan 2026',
        'location': 'Kinshasa, RDC',
        'type': 'Conférence',
        'price': 'Gratuit'
      },
      {
        'id': '2',
        'title': 'Formation Blockchain Avancée',
        'date': '20 Jan 2026',
        'location': 'En ligne',
        'type': 'Formation',
        'price': '50 USD'
      },
    ];
  }

  Future<void> _loadOpportunities() async {
    ref.read(_opportunitiesProvider.notifier).state = [
      {
        'id': '1',
        'title': 'Développeur Flutter Senior',
        'company': 'TechCorp Africa',
        'location': 'Remote',
        'salary': '3000-5000 USD/mois',
        'type': 'CDI'
      },
      {
        'id': '2',
        'title': 'Stage Marketing Digital',
        'company': 'StartupHub',
        'location': 'Lubumbashi',
        'salary': '500 USD/mois',
        'type': 'Stage'
      },
    ];
  }

  Future<void> _loadMarketDeals() async {
    ref.read(_marketDealsProvider.notifier).state = [
      {
        'id': '1',
        'name': 'iPhone 15 Pro Max',
        'price': '1200 USD',
        'oldPrice': '1500 USD',
        'discount': '-20%',
        'image': 'https://via.placeholder.com/200x200'
      },
      {
        'id': '2',
        'name': 'MacBook Air M3',
        'price': '999 USD',
        'oldPrice': '1299 USD',
        'discount': '-23%',
        'image': 'https://via.placeholder.com/200x200'
      },
    ];
  }

  Future<void> _loadGroups() async {
    ref.read(_groupsProvider.notifier).state = [
      {
        'id': '1',
        'name': 'Développeurs RDC',
        'members': 1250,
        'image': 'https://via.placeholder.com/100x100',
        'category': 'Tech'
      },
      {
        'id': '2',
        'name': 'Entrepreneurs Africa',
        'members': 3420,
        'image': 'https://via.placeholder.com/100x100',
        'category': 'Business'
      },
    ];
  }

  Future<void> _loadBirthdays() async {
    ref.read(_birthdaysProvider.notifier).state = [
      {
        'id': '1',
        'name': 'Marie K.',
        'avatar': 'https://via.placeholder.com/50x50',
        'message': 'Joyeux anniversaire !'
      },
      {
        'id': '2',
        'name': 'Jean P.',
        'avatar': 'https://via.placeholder.com/50x50',
        'message': "C'est son anniversaire aujourd'hui"
      },
    ];
  }

  Future<void> _loadMentors() async {
    ref.read(_mentorsProvider.notifier).state = [
      {
        'id': '1',
        'name': 'Dr. Sarah M.',
        'expertise': 'Intelligence Artificielle',
        'avatar': 'https://via.placeholder.com/50x50',
        'rating': 4.9
      },
      {
        'id': '2',
        'name': 'Prof. David K.',
        'expertise': 'Blockchain & Crypto',
        'avatar': 'https://via.placeholder.com/50x50',
        'rating': 4.8
      },
    ];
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
    ref.read(_suggestionsProvider.notifier).state =
        ref.read(_suggestionsProvider).where((s) => '${s.id}' != id).toList();
    try {
      await ref.read(networkServiceProvider).sendConnectionRequest(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Ent.green,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Ent.rPill)),
          content: Text('Demande envoyée à $name'),
        ),
      );
    } catch (e) {
      debugPrint('[Radar] connect error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Ent.live,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Ent.rPill)),
            content: const Text('Connexion impossible. Réessayez.'),
          ),
        );
      }
    }
  }

  Future<void> _onRefresh() async {
    HapticFeedback.mediumImpact();
    final feedType = ref.read(_feedTypeProvider);
    await ref
        .read(feedProvider.notifier)
        .loadFeed(feedType: feedType, force: true);
    _lastRefreshTime = DateTime.now();
    await Future.wait([
      _loadStories(),
      _loadSuggestions(),
      _loadFlashNews(),
      _loadEvents(),
      _loadOpportunities(),
      _loadMarketDeals(),
      _loadGroups(),
      _loadBirthdays(),
      _loadMentors(),
    ]);
    ref.invalidate(activeLiveSessionsProvider);
  }

  Future<void> _openCreateStory() async {
    final ok = await CreateStoryDialog.show(context);
    if (ok == true && mounted) {
      HapticFeedback.mediumImpact();
      await _loadStories();
    }
  }

  void _openCreatePost() {
    HapticFeedback.selectionClick();
    CreatePostDialog.show(context);
  }

  void _openCreateAudioSpace() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CreateAudioSpaceSheet(),
    );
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
      _scrollController.animateTo(0,
          duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
      return;
    }
    _safePush(app.route);
  }

  void _openChat() {
    HapticFeedback.selectionClick();
    try {
      context.go('/chat');
    } catch (e) {
      debugPrint('[Nav] Chat error: $e');
    }
  }

  void _scrollStoriesToEnd() {
    if (!_storyController.hasClients) return;
    final pos = _storyController.position;
    final atEnd = pos.pixels >= pos.maxScrollExtent - 24;
    _storyController.animateTo(
      atEnd ? 0 : pos.maxScrollExtent,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _openComments(String postId) async =>
      _safePush('/network/comments/$postId');

  @override
  void dispose() {
    _scrollController.dispose();
    _storyController.dispose();
    _scrollDebounce?.cancel();
    _navStopTimer?.cancel();
    _suggestionTimer?.cancel();
    super.dispose();
  }

  // ══════════════════════════════════════════════════════════════════════
  // FEUILLE APPS
  // ══════════════════════════════════════════════════════════════════════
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
            padding: const EdgeInsets.fromLTRB(Ent.s4, Ent.s3, Ent.s4, Ent.s3),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Ent.zincLight.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: Ent.s3),
                Row(
                  children: [
                    const _ThixLogo(size: 26),
                    const SizedBox(width: Ent.s2),
                    Text(
                      _t(l10n, 'thix_apps_title', 'Tous les services'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Ent.textMain(ctx),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Ent.s3),
                Flexible(
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 8,
                      childAspectRatio: 0.82,
                    ),
                    itemCount: _kThixApps.length,
                    itemBuilder: (c, i) {
                      final app = _kThixApps[i];
                      return GestureDetector(
                        onTap: () {
                          Navigator.pop(ctx);
                          _openApp(app);
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: app.bg,
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: app.fg.withValues(alpha: 0.25)),
                              ),
                              child: Icon(app.icon, size: 20, color: app.fg),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              app.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: Ent.textMain(ctx),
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
        ),
      ),
    );
  }

  void _openLanguageSheet() {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const LanguageSheet(),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final authAsync = ref.watch(authControllerProvider);
    final feedAsync = ref.watch(feedProvider);
    final currentUser = authAsync.valueOrNull;

    final liveSessions = ref.watch(activeLiveSessionsProvider).valueOrNull ??
        const <Map<String, dynamic>>[];
    final liveHostIds = liveSessions
        .map((s) => s['host_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet();
    final onlineIds = ref.watch(presenceProvider).onlineUserIds;
    final unreadChats = ref.watch(chatListProvider).totalUnread;
    final feedPosts = feedAsync.valueOrNull ?? const <NetworkPost>[];
    final barsVisible = ref.watch(_navVisibleProvider);

    if (currentUser == null) {
      return Scaffold(
        backgroundColor: Ent.surface(context),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _ThixLogo(size: 52),
              const SizedBox(height: Ent.s3),
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: Ent.green),
              ),
            ],
          ),
        ),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dividerColor = Ent.hairline(context);
    final topPad = MediaQuery.of(context).padding.top + 56;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        context.go('/');
      },
      child: Scaffold(
        backgroundColor: Ent.surface(context),
        body: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 250,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: isDark
                        ? const [Color(0xFF12271C), Color(0xFF0E0F11)]
                        : const [
                            Color(0xFFDCFCE7),
                            Color(0xFFEFF7F0),
                            Color(0xFFF4F8F5),
                          ],
                    stops: const [0.0, 0.6, 1.0],
                  ),
                ),
              ),
            ),
            RefreshIndicator(
              color: Ent.green,
              backgroundColor: Ent.card(context),
              onRefresh: _onRefresh,
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics()),
                slivers: [
                  SliverToBoxAdapter(child: SizedBox(height: topPad)),
                  SliverToBoxAdapter(
                    child: _buildStories(l10n, currentUser.id, liveHostIds,
                        currentUser.photoUrl, onlineIds),
                  ),
                  SliverToBoxAdapter(
                    child: _buildComposer(
                        l10n, currentUser.photoUrl, currentUser.id),
                  ),
                  SliverToBoxAdapter(
                    child: _buildHeroStatut(
                        l10n, currentUser.id, currentUser.photoUrl),
                  ),
                  SliverToBoxAdapter(
                    child: _buildStatsChips(
                        liveSessions.length,
                        ref.watch(_suggestionsProvider).length,
                        ref.watch(_storiesProvider).length),
                  ),
                  SliverToBoxAdapter(child: _buildFlashNews(l10n)),
                  SliverToBoxAdapter(child: _buildTrendingHashtags(l10n)),
                  SliverToBoxAdapter(
                      child: _buildRadarBand(l10n, liveHostIds)),
                  if (feedPosts
                      .any((p) => p.hasVideos && p.videoUrls.isNotEmpty))
                    SliverToBoxAdapter(child: _buildReels(l10n, feedPosts)),
                  SliverToBoxAdapter(child: _buildEvents(l10n)),
                  SliverToBoxAdapter(child: _buildOpportunities(l10n)),
                  SliverToBoxAdapter(child: _buildMarketDeals(l10n)),
                  SliverToBoxAdapter(
                      child: _buildFriendSuggestions(l10n, liveHostIds)),
                  SliverToBoxAdapter(child: _buildGroups(l10n)),
                  SliverToBoxAdapter(child: _buildBirthdays(l10n)),
                  SliverToBoxAdapter(child: _buildMentors(l10n)),
                  SliverToBoxAdapter(child: _buildAppsRail(l10n)),
                  const SliverToBoxAdapter(child: AudioSpacesStrip()),
                  SliverToBoxAdapter(child: _buildFeedHeader(l10n)),
                  feedAsync.when(
                    loading: () => SliverToBoxAdapter(
                        child: _buildShimmerFeed(context, dividerColor)),
                    error: (e, _) => SliverToBoxAdapter(
                      child: ColoredBox(
                        color: Ent.card(context),
                        child: Padding(
                          padding: const EdgeInsets.all(Ent.s5),
                          child: Center(
                            child: Text(
                              _t(l10n, 'network_error_generic', 'Erreur : $e',
                                  args: ['$e']),
                              style: ThixPolicy.bodyStyle.copyWith(
                                  color: Ent.live, fontSize: 12.5),
                            ),
                          ),
                        ),
                      ),
                    ),
                    data: (posts) {
                      if (posts.isEmpty) {
                        return SliverToBoxAdapter(
                          child: ColoredBox(
                              color: Ent.card(context), child: _buildEmpty(l10n)),
                        );
                      }
                      return SliverList.builder(
                        itemCount: posts.length,
                        itemBuilder: (c, i) {
                          final post = posts[i];
                          return Column(
                            children: [
                              if (i > 0)
                                Container(height: 1, color: dividerColor),
                              ColoredBox(
                                color: Ent.card(context),
                                child: _AuthorPostPager(
                                  key: ValueKey(post.id),
                                  post: post,
                                  currentProfileId: currentUser.id,
                                  isFirst: i == 0,
                                  onComment: _openComments,
                                  onShare: (p) => _showShareSheet(l10n, p),
                                  onDelete: (id) => ref
                                      .read(feedProvider.notifier)
                                      .deletePost(id),
                                ),
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 110)),
                ],
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: AnimatedSlide(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeInOutCubic,
                offset: barsVisible ? Offset.zero : const Offset(0, -1.2),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: barsVisible ? 1 : 0,
                  child: IgnorePointer(
                    ignoring: !barsVisible,
                    child: _buildHeader(l10n, unreadChats),
                  ),
                ),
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
                  child: IgnorePointer(
                    ignoring: !barsVisible,
                    child: _buildBottomNav(l10n, currentUser.id, unreadChats),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // HEADER
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildHeader(AppLocalizations l10n, int unreadChats) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final top = MediaQuery.of(context).padding.top;
    final localeCode =
        context.select<LocaleController, String>((c) => c.locale.languageCode);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          color: (isDark ? Ent.ink : Colors.white)
              .withValues(alpha: isDark ? 0.82 : 0.88),
          padding: EdgeInsets.fromLTRB(Ent.s4, top + Ent.s2, Ent.s3, Ent.s2),
          child: SizedBox(
            height: 42,
            child: Row(
              children: [
                const _ThixLogo(size: 34),
                const SizedBox(width: Ent.s2 + 2),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'THIX',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                        color: Ent.textMain(context),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Ent.green,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: Ent.s3),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _safePush('/network/search'),
                    child: Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: Ent.s3),
                      decoration: BoxDecoration(
                        color: isDark ? Ent.inkSoft : const Color(0xFFF1F4F9),
                        borderRadius: BorderRadius.circular(Ent.rPill),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.search_rounded,
                              size: 16, color: Ent.textSecondary(context)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _t(l10n, 'network_search_hint', 'Rechercher...'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 12,
                                  color: Ent.textSecondary(context)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: Ent.s2),
                _HeaderBtn(
                  icon: Icons.notifications_none_rounded,
                  badgeDot: true,
                  onTap: () => _safePush('/network/notifications'),
                ),
                const SizedBox(width: Ent.s2),
                _LanguageBtn(
                  localeCode: localeCode.toUpperCase(),
                  onTap: _openLanguageSheet,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // STORIES
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildStories(
      AppLocalizations l10n,
      String currentUserId,
      Set<String> liveHostIds,
      String? avatarUrl,
      Set<String> onlineIds) {
    final loading = ref.watch(_loadingStoriesProvider);
    final stories = ref.watch(_storiesProvider);

    if (loading) {
      return SizedBox(
        height: 100,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Ent.s4),
          itemCount: 6,
          separatorBuilder: (_, __) => const SizedBox(width: Ent.s3),
          itemBuilder: (_, __) => Column(children: [
            Container(
                width: 62,
                height: 62,
                decoration: const BoxDecoration(
                    color: Ent.mist, shape: BoxShape.circle)),
            const SizedBox(height: 6),
            Container(
                width: 40,
                height: 8,
                decoration: BoxDecoration(
                    color: Ent.mist, borderRadius: BorderRadius.circular(4))),
          ]),
        ),
      );
    }

    final myStories = stories.where((s) => s.userId == currentUserId).toList();
    final Map<String, List<NetworkStory>> grouped = {};
    for (final s in stories) {
      if (s.userId != currentUserId) {
        grouped.putIfAbsent(s.userId, () => []).add(s);
      }
    }
    final others = grouped.keys.toList();

    return SizedBox(
      height: 100,
      child: Stack(
        children: [
          ListView.separated(
            controller: _storyController,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 50, 4),
            itemCount: others.length + 1,
            separatorBuilder: (_, __) => const SizedBox(width: Ent.s3),
            itemBuilder: (c, i) {
              if (i == 0) {
                if (myStories.isNotEmpty) {
                  return _StoryCircle(
                    label: _t(l10n, 'nyika_you', 'Vous'),
                    imageUrl: myStories.first.userAvatar ?? avatarUrl,
                    online: true,
                    isLive: liveHostIds.contains(currentUserId),
                    addBadge: true,
                    onAdd: _openCreateStory,
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) =>
                            StoryViewer(stories: myStories, initialIndex: 0))),
                  );
                }
                return _StoryAddTile(
                  label: _t(l10n, 'nyika_add_story', 'Ajouter\nune story'),
                  onTap: _openCreateStory,
                );
              }
              final userId = others[i - 1];
              final userStories = grouped[userId]!;
              final first = userStories.first;
              return _StoryCircle(
                label: first.userName.split(' ').first,
                imageUrl: first.userAvatar,
                online: onlineIds.contains(userId),
                isLive: liveHostIds.contains(userId),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) =>
                        StoryViewer(stories: userStories, initialIndex: 0))),
              );
            },
          ),
          Positioned(
            right: 10,
            top: 12,
            child: GestureDetector(
              onTap: _scrollStoriesToEnd,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: Ent.card(context),
                  shape: BoxShape.circle,
                  boxShadow: Ent.shadow(Ent.ink, a: 0.14, blur: 8, y: 2),
                ),
                child: Icon(Icons.chevron_right_rounded,
                    size: 18, color: Ent.textMain(context)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // COMPOSER
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildComposer(
      AppLocalizations l10n, String? avatarUrl, String currentUserId) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.all(Ent.s3),
      decoration: BoxDecoration(
        color: Ent.card(context),
        borderRadius: BorderRadius.circular(Ent.rXl),
        boxShadow: Ent.shadow(Ent.ink, a: isDark ? 0.30 : 0.06, blur: 14, y: 4),
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => _safePush('/network/profile/$currentUserId'),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Ent.green, width: 2),
                  ),
                  child: ClipOval(
                    child: (avatarUrl != null && avatarUrl.isNotEmpty)
                        ? CachedNetworkImage(
                            imageUrl: avatarUrl,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => Container(
                              color: Ent.greenPale,
                              child: const Icon(Icons.person_rounded,
                                  size: 21, color: Ent.greenDeep),
                            ),
                          )
                        : Container(
                            color: Ent.greenPale,
                            child: const Icon(Icons.person_rounded,
                                size: 21, color: Ent.greenDeep),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: Ent.s3),
              Expanded(
                child: GestureDetector(
                  onTap: _openCreatePost,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: Ent.s3, vertical: 7),
                    decoration: BoxDecoration(
                      color: isDark ? Ent.inkSoft : const Color(0xFFF1F4F9),
                      borderRadius: BorderRadius.circular(Ent.rMd),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _t(l10n, 'network_quick_post_hint', 'Quoi de neuf ?'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Ent.textSecondary(context),
                          ),
                        ),
                        Text(
                          _t(l10n, 'nyika_composer_sub',
                              'Partagez vos idées, photos ou vidéos...'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: Ent.textSecondary(context)
                                .withValues(alpha: 0.75),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: Ent.s2),
              GestureDetector(
                onTap: _openCreatePost,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    gradient: Ent.brandGradient,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: Ent.shadow(Ent.green, a: 0.30, blur: 8, y: 2),
                  ),
                  child: const Icon(Icons.image_rounded,
                      size: 18, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: Ent.s2 + 2),
          Row(
            children: [
              _ComposerChip(
                icon: Icons.image_rounded,
                iconBg: const Color(0xFF7C3AED),
                chipBg: isDark ? Ent.inkSoft : Ent.lilas,
                label: _t(l10n, 'nyika_chip_photo', 'Photo'),
                onTap: _openCreatePost,
              ),
              const SizedBox(width: 6),
              _ComposerChip(
                icon: Icons.play_circle_rounded,
                iconBg: const Color(0xFFE11D48),
                chipBg: isDark ? Ent.inkSoft : Ent.rose,
                label: _t(l10n, 'nyika_chip_video', 'Vidéo'),
                onTap: _openCreatePost,
              ),
              const SizedBox(width: 6),
              _ComposerChip(
                icon: Icons.sensors_rounded,
                iconBg: const Color(0xFFEA580C),
                chipBg: isDark ? Ent.inkSoft : Ent.amber,
                label: _t(l10n, 'nyika_chip_live', 'En direct'),
                onTap: _openCreateAudioSpace,
              ),
              const SizedBox(width: 6),
              _ComposerChip(
                icon: Icons.group_rounded,
                iconBg: Ent.green,
                chipBg: isDark ? Ent.inkSoft : Ent.greenPale,
                label: _t(l10n, 'nyika_chip_group', 'Groupe'),
                onTap: () => _safePush('/chat/group/create'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // HERO STATUT
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildHeroStatut(
      AppLocalizations l10n, String currentUserId, String? avatarUrl) {
    final stories = ref.watch(_storiesProvider);
    final myStories = stories.where((s) => s.userId == currentUserId).toList();
    final hasStory = myStories.isNotEmpty;
    final cover = hasStory
        ? (myStories.first.imageUrl.isNotEmpty
            ? myStories.first.imageUrl
            : myStories.first.userAvatar)
        : avatarUrl;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: GestureDetector(
        onTap: hasStory
            ? () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) =>
                    StoryViewer(stories: myStories, initialIndex: 0)))
            : _openCreateStory,
        child: Container(
          height: 168,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            boxShadow: Ent.shadow(Ent.ink, a: 0.18, blur: 20, y: 8),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (cover != null && cover.isNotEmpty)
                CachedNetworkImage(
                  imageUrl: cover,
                  fit: BoxFit.cover,
                  placeholder: (_) => Container(color: Ent.ink),
                  errorWidget: (_, __, ___) => Container(color: Ent.ink),
                )
              else
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Ent.ink, Ent.inkSoft, Ent.greenDeep],
                    ),
                  ),
                ),
              Positioned(
                right: -30,
                top: -30,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Ent.greenSoft.withValues(alpha: 0.35),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Ent.ink.withValues(alpha: 0.25),
                      Colors.transparent,
                      Ent.ink.withValues(alpha: 0.78),
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
              Positioned(
                top: 10,
                left: 12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(Ent.rPill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                            color: Ent.green, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        hasStory
                            ? _t(l10n, 'nyika_statut_live', 'Statut en ligne')
                            : _t(l10n, 'nyika_statut_idle',
                                'Aucun statut actif'),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Ent.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                bottom: 12,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                    text: 'Connectez · ',
                                    style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white)),
                                TextSpan(
                                    text: 'Partagez · ',
                                    style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w900,
                                        color: Ent.greenSoft)),
                                TextSpan(
                                    text: 'Créez',
                                    style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white)),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _t(l10n, 'thix_hero_sub',
                                'Your Hub, Your Universe — en direct.'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 10.5,
                                color: Colors.white.withValues(alpha: 0.8)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: Ent.s2),
                    GestureDetector(
                      onTap: hasStory
                          ? () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => StoryViewer(
                                  stories: myStories, initialIndex: 0)))
                          : _openCreateStory,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 13, vertical: 9),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(Ent.rPill),
                          boxShadow: Ent.shadow(Ent.ink,
                              a: 0.3, blur: 10, y: 3),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              hasStory
                                  ? Icons.play_arrow_rounded
                                  : Icons.add_photo_alternate_outlined,
                              size: 14,
                              color: Ent.ink,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              hasStory
                                  ? _t(l10n, 'nyika_hero_cta_view', 'Voir')
                                  : _t(l10n, 'nyika_hero_cta_post', 'Statut'),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Ent.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // STATS CHIPS
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildStatsChips(int lives, int radar, int stories) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Row(children: [
        _StatChip(
            icon: Icons.sensors_rounded,
            color: Ent.live,
            value: '$lives',
            label: 'Lives en cours'),
        const SizedBox(width: 6),
        _StatChip(
            icon: Icons.radar_rounded,
            color: Ent.green,
            value: '$radar',
            label: 'Profils radar'),
        const SizedBox(width: 6),
        _StatChip(
            icon: Icons.star_rounded,
            color: const Color(0xFFF59E0B),
            value: '$stories',
            label: 'Stories actives'),
      ]),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // FLASH NEWS
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildFlashNews(AppLocalizations l10n) {
    final news = ref.watch(_flashNewsProvider);
    if (news.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: Ent.live,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(Icons.flash_on_rounded,
                    size: 13, color: Colors.white),
              ),
              const SizedBox(width: 7),
              Text(
                _t(l10n, 'thix_flash_news', 'Flash News'),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Ent.textMain(context),
                  letterSpacing: -0.2,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _safePush('/thix-info'),
                child: Text(
                  _t(l10n, 'nyika_see_all', 'Tout voir'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Ent.green,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ]),
          ),
          SizedBox(
            height: 180,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: news.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (c, i) {
                final article = news[i];
                return GestureDetector(
                  onTap: () => _safePush('/thix-info/article/${article['id']}'),
                  child: Container(
                    width: 260,
                    decoration: BoxDecoration(
                      color: Ent.card(context),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: Ent.shadow(Ent.ink, a: 0.12, blur: 12, y: 4),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CachedNetworkImage(
                          imageUrl: article['image'] ?? '',
                          height: 90,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          placeholder: (_) =>
                              Container(color: Ent.mist, height: 90),
                          errorWidget: (_, __, ___) =>
                              Container(color: Ent.mist, height: 90),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Ent.live.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  article['category'] ?? 'News',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: Ent.live,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                article['title'] ?? '',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: Ent.textMain(context),
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                article['time'] ?? '',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Ent.textSecondary(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // TENDANCES
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildTrendingHashtags(AppLocalizations l10n) {
    final hashtags = ref.watch(_trendingHashtagsProvider);
    if (hashtags.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Ent.greenPale, Ent.green.withValues(alpha: 0.1)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Ent.green.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.trending_up_rounded,
                    size: 18, color: Ent.greenDeep),
                const SizedBox(width: 6),
                Text(
                  _t(l10n, 'thix_trending', 'Tendances'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Ent.greenDeep,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: hashtags.take(8).map((tag) {
                return GestureDetector(
                  onTap: () => _safePush('/hashtag/$tag'),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(Ent.rPill),
                      boxShadow: Ent.shadow(Ent.green, a: 0.15, blur: 6, y: 2),
                    ),
                    child: Text(
                      '#$tag',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Ent.greenDeep,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // RADAR BAND
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildRadarBand(AppLocalizations l10n, Set<String> liveHostIds) {
    final suggestions = ref.watch(_suggestionsProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF22C55E), Ent.green],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: Ent.shadow(Ent.greenDeep, a: 0.35, blur: 16, y: 6),
            ),
            child: Row(
              children: [
                const _RadarArt(size: 64, color: Ent.ink),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Radar Nyika',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: Ent.ink,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _t(l10n, 'nyika_radar_sub',
                            'Trouvez les gens autour de vous'),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Ent.ink.withValues(alpha: 0.72),
                        ),
                      ),
                      const SizedBox(height: 9),
                      GestureDetector(
                        onTap: _scanRadar,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 8),
                          decoration: BoxDecoration(
                            color: Ent.ink,
                            borderRadius: BorderRadius.circular(Ent.rPill),
                          ),
                          child: _scanning
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const SizedBox(
                                        width: 12,
                                        height: 12,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white)),
                                    const SizedBox(width: 7),
                                    Text(
                                      _t(l10n, 'nyika_radar_scanning',
                                          'Scan en cours…'),
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800),
                                    ),
                                  ],
                                )
                              : Text(
                                  _t(l10n, 'nyika_radar_activate', 'Activer'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (suggestions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SizedBox(
                height: 92,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: suggestions.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (c, i) {
                    final u = suggestions[i];
                    final name = '${u.name}';
                    final avatar = u.avatar as String?;
                    final id = '${u.id}';
                    final isLive = liveHostIds.contains(id);
                    return GestureDetector(
                      onTap: () => _safePush('/network/profile/$id'),
                      child: Container(
                        width: 76,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: Ent.card(context),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Ent.hairline(context)),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                EntAvatar(
                                    size: 40, imageUrl: avatar, isLive: isLive),
                                Positioned(
                                  bottom: -3,
                                  right: -3,
                                  child: GestureDetector(
                                    onTap: () => _connect(u),
                                    child: Container(
                                      width: 18,
                                      height: 18,
                                      decoration: BoxDecoration(
                                        color: Ent.green,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: Ent.card(context), width: 1.6),
                                      ),
                                      child: const Icon(
                                        Icons.add_rounded,
                                        size: 11,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Text(
                                name.split(' ').first,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Ent.textMain(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // REELS (MÉTHODE MANQUANTE — AJOUTÉE)
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildReels(AppLocalizations l10n, List<NetworkPost> posts) {
    final reels = posts
        .where((p) => p.hasVideos && p.videoUrls.isNotEmpty)
        .take(10)
        .toList();
    if (reels.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Ent.ink,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.movie_filter_rounded,
                    size: 14, color: Colors.white),
              ),
              const SizedBox(width: 8),
              Text(
                _t(l10n, 'nyika_reels', 'Reels'),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Ent.textMain(context),
                  letterSpacing: -0.2,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _safePush('/network/discover'),
                child: Text(
                  _t(l10n, 'nyika_see_all', 'Tout voir'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Ent.green,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ]),
          ),
          SizedBox(
            height: 186,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: reels.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (c, i) {
                final post = reels[i];
                final url = post.videoUrls.first;
                final caption = pcPlainText('${post.content}').split('\n').first;
                return GestureDetector(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => PcFullScreenVideoPlayer(videoUrl: url))),
                  child: Container(
                    width: 112,
                    decoration: BoxDecoration(
                      color: Ent.ink,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow:
                          Ent.shadow(Ent.ink, a: 0.18, blur: 10, y: 4),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        PcVideoThumbTile(
                          videoUrl: url,
                          onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) =>
                                      PcFullScreenVideoPlayer(videoUrl: url))),
                        ),
                        Positioned(
                          top: 6,
                          right: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.bolt_rounded,
                                    size: 10, color: Colors.white),
                                const SizedBox(width: 3),
                                Text(
                                  pcCount(post.likesCount),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 8,
                          right: 8,
                          bottom: 8,
                          child: Text(
                            caption.isEmpty ? 'Reel' : caption,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                              shadows: [
                                Shadow(color: Colors.black54, blurRadius: 4),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // ÉVÉNEMENTS (MÉTHODE MANQUANTE — AJOUTÉE)
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildEvents(AppLocalizations l10n) {
    final events = ref.watch(_eventsProvider);
    if (events.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Ent.sky,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.event_rounded,
                    size: 14, color: Color(0xFF1D4ED8)),
              ),
              const SizedBox(width: 8),
              Text(
                _t(l10n, 'thix_events', 'Événements'),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Ent.textMain(context),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _safePush('/thix-event'),
                child: Text(
                  _t(l10n, 'nyika_see_all', 'Tout voir'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Ent.green,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ]),
          ),
          SizedBox(
            height: 130,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: events.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (c, i) {
                final e = events[i];
                return GestureDetector(
                  onTap: () => _safePush('/thix-event/${e['id']}'),
                  child: Container(
                    width: 220,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Ent.card(context),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Ent.hairline(context)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1D4ED8)
                                  .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              e['type'] ?? 'Event',
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1D4ED8),
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            e['price'] ?? 'Gratuit',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Ent.green,
                            ),
                          ),
                        ]),
                        const SizedBox(height: 6),
                        Text(
                          e['title'] ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Ent.textMain(context),
                            height: 1.2,
                          ),
                        ),
                        const Spacer(),
                        Row(children: [
                          Icon(Icons.calendar_today_rounded,
                              size: 11, color: Ent.textSecondary(context)),
                          const SizedBox(width: 4),
                          Text(
                            e['date'] ?? '',
                            style: TextStyle(
                              fontSize: 10,
                              color: Ent.textSecondary(context),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 3),
                        Row(children: [
                          Icon(Icons.location_on_rounded,
                              size: 11, color: Ent.textSecondary(context)),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              e['location'] ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                color: Ent.textSecondary(context),
                              ),
                            ),
                          ),
                        ]),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // OPPORTUNITÉS (MÉTHODE MANQUANTE — AJOUTÉE)
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildOpportunities(AppLocalizations l10n) {
    final opps = ref.watch(_opportunitiesProvider);
    if (opps.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Ent.amber,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.work_outline_rounded,
                    size: 14, color: Color(0xFFB54708)),
              ),
              const SizedBox(width: 8),
              Text(
                _t(l10n, 'thix_opportunities', 'Opportunités'),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Ent.textMain(context),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _safePush('/opportunities'),
                child: Text(
                  _t(l10n, 'nyika_see_all', 'Tout voir'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Ent.green,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ]),
          ),
          SizedBox(
            height: 120,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: opps.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (c, i) {
                final o = opps[i];
                return GestureDetector(
                  onTap: () => _safePush('/opportunities/${o['id']}'),
                  child: Container(
                    width: 230,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Ent.card(context),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Ent.hairline(context)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFB54708)
                                  .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              o['type'] ?? 'CDI',
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFB54708),
                              ),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 6),
                        Text(
                          o['title'] ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Ent.textMain(context),
                          ),
                        ),
                        Text(
                          o['company'] ?? '',
                          style: TextStyle(
                            fontSize: 11,
                            color: Ent.textSecondary(context),
                          ),
                        ),
                        const Spacer(),
                        Row(children: [
                          Icon(Icons.attach_money_rounded,
                              size: 12, color: Ent.green),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              o['salary'] ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Ent.green,
                              ),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 2),
                        Row(children: [
                          Icon(Icons.location_on_rounded,
                              size: 11, color: Ent.textSecondary(context)),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              o['location'] ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                color: Ent.textSecondary(context),
                              ),
                            ),
                          ),
                        ]),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // MARCHÉ (MÉTHODE MANQUANTE — AJOUTÉE)
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildMarketDeals(AppLocalizations l10n) {
    final deals = ref.watch(_marketDealsProvider);
    if (deals.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Ent.amber,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.storefront_rounded,
                    size: 14, color: Color(0xFFB54708)),
              ),
              const SizedBox(width: 8),
              Text(
                _t(l10n, 'thix_market', 'Marché du jour'),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Ent.textMain(context),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _safePush('/market'),
                child: Text(
                  _t(l10n, 'nyika_see_all', 'Tout voir'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Ent.green,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ]),
          ),
          SizedBox(
            height: 190,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: deals.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (c, i) {
                final d = deals[i];
                return GestureDetector(
                  onTap: () => _safePush('/market/product/${d['id']}'),
                  child: Container(
                    width: 140,
                    decoration: BoxDecoration(
                      color: Ent.card(context),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow:
                          Ent.shadow(Ent.ink, a: 0.08, blur: 8, y: 3),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          children: [
                            CachedNetworkImage(
                              imageUrl: d['image'] ?? '',
                              height: 100,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              placeholder: (_) =>
                                  Container(color: Ent.mist, height: 100),
                              errorWidget: (_, __, ___) =>
                                  Container(color: Ent.mist, height: 100),
                            ),
                            Positioned(
                              top: 6,
                              left: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Ent.live,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  d['discount'] ?? '',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                d['name'] ?? '',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Ent.textMain(context),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                d['price'] ?? '',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  color: Ent.green,
                                ),
                              ),
                              Text(
                                d['oldPrice'] ?? '',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Ent.textSecondary(context),
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // SUGGESTIONS AMIS (MÉTHODE MANQUANTE — AJOUTÉE)
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildFriendSuggestions(
      AppLocalizations l10n, Set<String> liveHostIds) {
    final suggestions = ref.watch(_suggestionsProvider);
    if (suggestions.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Ent.greenPale,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.person_add_rounded,
                    size: 14, color: Ent.greenDeep),
              ),
              const SizedBox(width: 8),
              Text(
                _t(l10n, 'thix_friend_suggestions', 'Suggestions pour vous'),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Ent.textMain(context),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _safePush('/network/connections'),
                child: Text(
                  _t(l10n, 'nyika_see_all', 'Tout voir'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Ent.green,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ]),
          ),
          SizedBox(
            height: 140,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: suggestions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (c, i) {
                final u = suggestions[i];
                final name = '${u.name}';
                final avatar = u.avatar as String?;
                final id = '${u.id}';
                final isLive = liveHostIds.contains(id);
                return Container(
                  width: 110,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Ent.card(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Ent.hairline(context)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: () => _safePush('/network/profile/$id'),
                        child: EntAvatar(
                            size: 48, imageUrl: avatar, isLive: isLive),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        name.split(' ').first,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Ent.textMain(context),
                        ),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: () => _connect(u),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Ent.green,
                            borderRadius: BorderRadius.circular(Ent.rPill),
                          ),
                          child: const Text(
                            'Connecter',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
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
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // GROUPES (MÉTHODE MANQUANTE — AJOUTÉE)
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildGroups(AppLocalizations l10n) {
    final groups = ref.watch(_groupsProvider);
    if (groups.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Ent.mint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.group_rounded,
                    size: 14, color: Ent.greenDeep),
              ),
              const SizedBox(width: 8),
              Text(
                _t(l10n, 'thix_groups', 'Groupes suggérés'),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Ent.textMain(context),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _safePush('/network/communities'),
                child: Text(
                  _t(l10n, 'nyika_see_all', 'Tout voir'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Ent.green,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ]),
          ),
          SizedBox(
            height: 150,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: groups.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (c, i) {
                final g = groups[i];
                return GestureDetector(
                  onTap: () => _safePush('/network/community/${g['id']}'),
                  child: Container(
                    width: 170,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Ent.card(context),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Ent.hairline(context)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CachedNetworkImage(
                          imageUrl: g['image'] ?? '',
                          height: 60,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          placeholder: (_) =>
                              Container(color: Ent.mist, height: 60),
                          errorWidget: (_, __, ___) => Container(
                              color: Ent.mist, height: 60),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          g['name'] ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Ent.textMain(context),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${g['members'] ?? 0} membres',
                          style: TextStyle(
                            fontSize: 10,
                            color: Ent.textSecondary(context),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Ent.green.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            g['category'] ?? 'Groupe',
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: Ent.greenDeep,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // ANNIVERSAIRES (MÉTHODE MANQUANTE — AJOUTÉE)
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildBirthdays(AppLocalizations l10n) {
    final birthdays = ref.watch(_birthdaysProvider);
    if (birthdays.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Ent.rose,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.cake_rounded,
                    size: 14, color: Color(0xFFB42318)),
              ),
              const SizedBox(width: 8),
              Text(
                _t(l10n, 'thix_birthdays', 'Anniversaires'),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Ent.textMain(context),
                ),
              ),
            ]),
          ),
          SizedBox(
            height: 100,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: birthdays.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (c, i) {
                final b = birthdays[i];
                return Container(
                  width: 200,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Ent.rose,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      EntAvatar(size: 40, imageUrl: b['avatar'] as String?),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              b['name'] ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Ent.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              b['message'] ?? '',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                color: Ent.ink.withValues(alpha: 0.7),
                              ),
                            ),
                          ],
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
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // MENTORS (MÉTHODE MANQUANTE — AJOUTÉE)
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildMentors(AppLocalizations l10n) {
    final mentors = ref.watch(_mentorsProvider);
    if (mentors.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Ent.lilas,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.school_rounded,
                    size: 14, color: Color(0xFF7C3AED)),
              ),
              const SizedBox(width: 8),
              Text(
                _t(l10n, 'thix_mentors', 'Mentors disponibles'),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Ent.textMain(context),
                ),
              ),
            ]),
          ),
          SizedBox(
            height: 140,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: mentors.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (c, i) {
                final m = mentors[i];
                return Container(
                  width: 140,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Ent.card(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Ent.hairline(context)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      EntAvatar(size: 42, imageUrl: m['avatar'] as String?),
                      const SizedBox(height: 6),
                      Text(
                        m['name'] ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: Ent.textMain(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        m['expertise'] ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 9.5,
                          color: Ent.textSecondary(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.star_rounded,
                              size: 12, color: Color(0xFFF59E0B)),
                          const SizedBox(width: 2),
                          Text(
                            '${m['rating'] ?? 0}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFF59E0B),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // APPS RAIL (MÉTHODE MANQUANTE — AJOUTÉE)
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildAppsRail(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(children: [
              const _ThixLogo(size: 20),
              const SizedBox(width: 8),
              Text(
                _t(l10n, 'thix_all_apps', 'Services THIX'),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Ent.textMain(context),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _openAppsSheet(l10n),
                child: Text(
                  _t(l10n, 'nyika_see_all', 'Tout voir'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Ent.green,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ]),
          ),
          SizedBox(
            height: 78,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: _kThixApps.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (c, i) {
                final app = _kThixApps[i];
                return GestureDetector(
                  onTap: () => _openApp(app),
                  child: SizedBox(
                    width: 68,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: app.bg,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: app.fg.withValues(alpha: 0.25)),
                          ),
                          child: Icon(app.icon, size: 20, color: app.fg),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          app.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: Ent.textMain(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // FEED HEADER
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildFeedHeader(AppLocalizations l10n) {
    final feedType = ref.watch(_feedTypeProvider);
    final filters = {
      'foryou': _t(l10n, 'network_filter_foryou', 'Pour vous'),
      'network': _t(l10n, 'network_filter_network', 'Réseau'),
      'recent': _t(l10n, 'network_filter_recent', 'Récents'),
      'popular': _t(l10n, 'network_filter_popular', 'Populaires'),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _t(l10n, 'nyika_feed_title', "Fil d'actualité"),
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: Ent.textMain(context),
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 7),
          SizedBox(
            height: 28,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: filters.entries.map((e) {
                final active = feedType == e.key;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () {
                      if (active) return;
                      ref.read(_feedTypeProvider.notifier).state = e.key;
                      ref
                          .read(feedProvider.notifier)
                          .loadFeed(feedType: e.key, force: true);
                      _lastRefreshTime = DateTime.now();
                      HapticFeedback.lightImpact();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: active ? Ent.green : Ent.card(context),
                        borderRadius: BorderRadius.circular(Ent.rPill),
                        border: Border.all(
                            color: active ? Ent.green : Ent.hairline(context),
                            width: 1),
                      ),
                      child: Text(
                        e.value,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: active
                              ? Colors.white
                              : Ent.textSecondary(context),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // SHIMMER
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildShimmerFeed(BuildContext context, Color dividerColor) {
    return _Shimmer(
      child: Column(
        children: List.generate(
          2,
          (i) => Column(
            children: [
              if (i > 0) Container(height: 1, color: dividerColor),
              ColoredBox(
                color: Ent.card(context),
                child: Padding(
                  padding: const EdgeInsets.all(Ent.s3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                            width: 38,
                            height: 38,
                            decoration: const BoxDecoration(
                                color: Ent.mist, shape: BoxShape.circle)),
                        const SizedBox(width: Ent.s2),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                  height: 11,
                                  width: 130,
                                  decoration: BoxDecoration(
                                      color: Ent.mist,
                                      borderRadius:
                                          BorderRadius.circular(5))),
                              const SizedBox(height: 5),
                              Container(
                                  height: 8,
                                  width: 84,
                                  decoration: BoxDecoration(
                                      color: Ent.mist,
                                      borderRadius:
                                          BorderRadius.circular(4))),
                            ],
                          ),
                        ),
                      ]),
                      const SizedBox(height: Ent.s3),
                      Container(
                          height: 9,
                          decoration: BoxDecoration(
                              color: Ent.mist,
                              borderRadius: BorderRadius.circular(4))),
                      const SizedBox(height: 5),
                      Container(
                          height: 9,
                          width: 200,
                          decoration: BoxDecoration(
                              color: Ent.mist,
                              borderRadius: BorderRadius.circular(4))),
                      const SizedBox(height: Ent.s3),
                      Container(
                          height: 140,
                          decoration: BoxDecoration(
                              color: Ent.mist,
                              borderRadius: BorderRadius.circular(Ent.rMd))),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // EMPTY
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildEmpty(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.all(Ent.s5),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(Ent.s4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Ent.green.withValues(alpha: 0.10),
            ),
            child: const Icon(Icons.feed_outlined, size: 26, color: Ent.green),
          ),
          const SizedBox(height: Ent.s2),
          Text(
            _t(l10n, 'network_empty_feed', 'Rien à afficher pour le moment'),
            style: ThixPolicy.bodyStyle.copyWith(
              color: Ent.textSecondary(context),
              fontWeight: FontWeight.w600,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: Ent.s3),
          OutlinedButton.icon(
            onPressed: _onRefresh,
            icon: const Icon(Icons.refresh_rounded, size: 15),
            style: OutlinedButton.styleFrom(
              foregroundColor: Ent.green,
              side: BorderSide(color: Ent.green.withValues(alpha: 0.35)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Ent.rPill)),
              padding: const EdgeInsets.symmetric(
                  horizontal: Ent.s3, vertical: 6),
              textStyle: const TextStyle(
                  fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
            label: Text(_t(l10n, 'common_refresh', 'Actualiser')),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // SHARE SHEET
  // ══════════════════════════════════════════════════════════════════════
  void _showShareSheet(AppLocalizations l10n, dynamic post) {
    final link = 'https://thix.id/network/post/${post.id}';
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => EntGlass(
        radius: 22,
        alpha: 0.97,
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: Ent.s3),
              Container(
                width: 34,
                height: 4,
                decoration: BoxDecoration(
                  color: Ent.zincLight.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: Ent.s2),
              ListTile(
                dense: true,
                leading: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: Ent.green.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.link_rounded,
                      color: Ent.green, size: 18),
                ),
                title: Text(
                  _t(l10n, 'network_copy_link', 'Copier le lien'),
                  style: ThixPolicy.bodyStyle.copyWith(
                    color: Ent.textMain(context),
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: link));
                  try {
                    await ref
                        .read(networkServiceProvider)
                        .sharePost('${post.id}');
                  } catch (e) {
                    debugPrint('[Share] Error: $e');
                  }
                  if (mounted) Navigator.pop(context);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: Ent.ink,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Ent.rPill)),
                      content:
                          Text(_t(l10n, 'network_link_copied', 'Lien copié')),
                    ));
                  }
                },
              ),
              ListTile(
                dense: true,
                leading: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: Ent.zincLight.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close_rounded,
                      color: Ent.zinc, size: 18),
                ),
                title: Text(
                  _t(l10n, 'common_close', 'Fermer'),
                  style: ThixPolicy.bodyStyle.copyWith(
                      color: Ent.textMain(context), fontSize: 13.5),
                ),
                onTap: () => Navigator.pop(context),
              ),
              const SizedBox(height: Ent.s2),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // BOTTOM NAV
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildBottomNav(
      AppLocalizations l10n, String currentUserId, int unread) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? Ent.inkSoft : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow:
            Ent.shadow(Ent.ink, a: isDark ? 0.5 : 0.12, blur: 22, y: -4),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              _NavTab(
                icon: _activeNav == 0 ? Icons.home_rounded : Icons.home_outlined,
                label: _t(l10n, 'network_nav_home', 'Accueil'),
                active: _activeNav == 0,
                onTap: () {
                  setState(() => _activeNav = 0);
                  _scrollController.animateTo(0,
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOut);
                },
              ),
              _NavTab(
                icon: Icons.apps_rounded,
                label: _t(l10n, 'thix_nav_apps', 'Apps'),
                active: false,
                onTap: () => _openAppsSheet(l10n),
              ),
              SizedBox(
                width: 66,
                child: Center(
                  child: Transform.translate(
                    offset: const Offset(0, -14),
                    child: GestureDetector(
                      onTap: _openCreatePost,
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: Ent.brandGradient,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.6),
                              width: 2),
                          boxShadow: Ent.shadow(Ent.greenDeep,
                              a: 0.45, blur: 16, y: 6),
                        ),
                        child: const Icon(Icons.add_rounded,
                            color: Colors.white, size: 25),
                      ),
                    ),
                  ),
                ),
              ),
              _NavTab(
                icon: Icons.messenger_outline_rounded,
                label: _t(l10n, 'network_nav_messages', 'Messages'),
                active: false,
                badge: unread,
                onTap: () {
                  setState(() => _activeNav = 3);
                  _openChat();
                },
              ),
              _NavTab(
                icon: Icons.person_outline_rounded,
                label: _t(l10n, 'nyika_nav_profile', 'Profil'),
                active: false,
                onTap: () => _safePush('/network/profile/$currentUserId'),
              ),
            ],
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

  const _AuthorPostPager({
    super.key,
    required this.post,
    required this.currentProfileId,
    required this.onComment,
    required this.onShare,
    required this.onDelete,
    this.isFirst = false,
  });

  @override
  ConsumerState<_AuthorPostPager> createState() => _AuthorPostPagerState();
}

class _AuthorPostPagerState extends ConsumerState<_AuthorPostPager> {
  String? _shownId;
  double _dx = 0;
  int _moveDir = 0;

  String get _currentId => _shownId ?? widget.post.id;

  List<NetworkPost> _merged() {
    final authorPosts =
        ref.read(userPostsProvider(widget.post.userId)).valueOrNull ??
            const <NetworkPost>[];
    final list = <NetworkPost>[widget.post];
    for (final p in authorPosts) {
      if (p.id != widget.post.id && !list.any((x) => x.id == p.id)) {
        list.add(p);
      }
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

    return Stack(
      children: [
        GestureDetector(
          onHorizontalDragUpdate: (d) {
            setState(() => _dx = (_dx + d.delta.dx).clamp(-110.0, 110.0));
          },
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
                final dx = _moveDir >= 0 ? 1.0 : -1.0;
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: Offset(dx * 0.12, 0),
                    end: Offset.zero,
                  ).animate(anim),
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
            right: 6,
            top: 0,
            bottom: 0,
            child: Center(
              child: IgnorePointer(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: _dx != 0 ||
                          safeIdx !=
                              posts.indexWhere((p) => p.id == widget.post.id)
                      ? 1
                      : 0.55,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                    decoration: BoxDecoration(
                      color: Ent.ink.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.chevron_left_rounded,
                            size: 12,
                            color: safeIdx > 0 ? Ent.greenSoft : Colors.white38),
                        Text(
                          '${safeIdx + 1}/${posts.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            size: 12,
                            color: safeIdx < posts.length - 1
                                ? Ent.greenSoft
                                : Colors.white38),
                      ],
                    ),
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
// COMPOSANTS
// ════════════════════════════════════════════════════════════════════════════
class _HeaderBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool badgeDot;
  final int badgeCount;

  const _HeaderBtn({
    required this.icon,
    required this.onTap,
    this.badgeDot = false,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: isDark ? Ent.inkSoft : const Color(0xFFF1F4F9),
          shape: BoxShape.circle,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, size: 19, color: isDark ? Colors.white : Ent.ink),
            if (badgeCount > 0)
              Positioned(
                top: 5,
                right: 4,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: Ent.live,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: isDark ? Ent.inkSoft : Colors.white, width: 1.4),
                  ),
                  child: Text(
                    badgeCount > 9 ? '9+' : '$badgeCount',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900),
                  ),
                ),
              )
            else if (badgeDot)
              Positioned(
                top: 8,
                right: 9,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: Ent.live,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: isDark ? Ent.inkSoft : Colors.white, width: 1.2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LanguageBtn extends StatelessWidget {
  final String localeCode;
  final VoidCallback onTap;

  const _LanguageBtn({required this.localeCode, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: isDark ? Ent.inkSoft : const Color(0xFFF1F4F9),
          borderRadius: BorderRadius.circular(19),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.language_rounded,
                size: 16, color: isDark ? Colors.white : Ent.ink),
            const SizedBox(width: 4),
            Text(
              localeCode,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : Ent.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoryAddTile extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _StoryAddTile({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 66,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Ent.green, width: 2.5),
              ),
              child: Center(
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    gradient: Ent.brandGradient,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.add_rounded,
                      color: Colors.white, size: 23),
                ),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: Ent.textMain(context),
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoryCircle extends StatelessWidget {
  final String label;
  final String? imageUrl;
  final bool online;
  final bool isLive;
  final bool addBadge;
  final VoidCallback onTap;
  final VoidCallback? onAdd;

  const _StoryCircle({
    required this.label,
    required this.imageUrl,
    this.online = false,
    this.isLive = false,
    this.addBadge = false,
    required this.onTap,
    this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 66,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: isLive
                        ? const LinearGradient(
                            colors: [Ent.live, Color(0xFFB91C1C)])
                        : Ent.storyRing,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: Ent.surface(context), width: 2),
                    ),
                    child: ClipOval(
                      child: (imageUrl != null && imageUrl!.isNotEmpty)
                          ? CachedNetworkImage(
                              imageUrl: imageUrl!,
                              fit: BoxFit.cover,
                              placeholder: (_, __) =>
                                  Container(color: Ent.mist),
                              errorWidget: (_, __, ___) => Container(
                                color: Ent.mist,
                                child: const Icon(Icons.person_rounded,
                                    size: 25, color: Ent.zincLight),
                              ),
                            )
                          : Container(
                              color: Ent.mist,
                              child: const Icon(Icons.person_rounded,
                                  size: 25, color: Ent.zincLight),
                            ),
                    ),
                  ),
                ),
                if (addBadge)
                  Positioned(
                    bottom: 2,
                    right: 0,
                    child: GestureDetector(
                      onTap: onAdd,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1877F2),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(Icons.add_rounded,
                            size: 12, color: Colors.white),
                      ),
                    ),
                  ),
                if (isLive)
                  Positioned(
                    bottom: -4,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: Ent.live,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.white, width: 1),
                        ),
                        child: const Text(
                          'LIVE',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 7.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: Ent.textMain(context),
              ),
            ),
            const SizedBox(height: 3),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color:
                    isLive ? Ent.live : (online ? Ent.success : Ent.mist),
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComposerChip extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color chipBg;
  final String label;
  final VoidCallback onTap;
  const _ComposerChip({
    required this.icon,
    required this.iconBg,
    required this.chipBg,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 36,
          decoration: BoxDecoration(
            color: chipBg,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(4.5),
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(icon, size: 12, color: Colors.white),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Ent.textMain(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;
  const _StatChip({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Ent.card(context),
          borderRadius: BorderRadius.circular(15),
          boxShadow: Ent.shadow(Ent.ink, a: 0.05, blur: 10, y: 3),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 6),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: Ent.textMain(context),
                ),
              ),
            ]),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  TextStyle(fontSize: 9.5, color: Ent.textSecondary(context)),
            ),
          ],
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

  const _NavTab({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = active
        ? Ent.green
        : (isDark ? Colors.white70 : Ent.ink.withValues(alpha: 0.72));
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, size: 21, color: color),
                if (badge > 0)
                  Positioned(
                    top: -4,
                    right: -8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: Ent.live,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: isDark ? Ent.inkSoft : Colors.white,
                            width: 1.2),
                      ),
                      child: Text(
                        badge > 9 ? '9+' : '$badge',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: active ? FontWeight.w900 : FontWeight.w600,
                color: color,
              ),
            ),
            Container(
              margin: const EdgeInsets.only(top: 3),
              width: active ? 18 : 0,
              height: 3,
              decoration: BoxDecoration(
                color: Ent.green,
                borderRadius: BorderRadius.circular(2),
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

class _ShimmerState extends State<_Shimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            final slide =
                Tween<double>(begin: -1.2, end: 2.2).transform(_c.value);
            return LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: isDark
                  ? const [
                      Color(0xFF17181C),
                      Color(0xFF232428),
                      Color(0xFF17181C)
                    ]
                  : const [
                      Color(0xFFF3F4F6),
                      Colors.white,
                      Color(0xFFF3F4F6)
                    ],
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
