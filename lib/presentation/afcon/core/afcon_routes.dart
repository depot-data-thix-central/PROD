// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/core/afcon_routes.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🧭 ROUTES CAN 2027 — go_router (spread dans AppRouter)
// ─ AfconRouter.routes : List<RouteBase> à étaler dans app_router.dart
// ─ ProviderScope partagé (l'app hôte utilise package:provider)
// ─ Aucune dépendance circulaire vers app_router.dart
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/afcon_models.dart';
import '../pages/afcon_home_page.dart';
import '../pages/afcon_matches_page.dart'; // ✅ AJOUT : hub Matchs & Calendrier
import '../pages/groups/group_standings_page.dart';
import '../pages/matches/bracket_page.dart'; // ✅ AJOUT : tableau final interactif
import '../pages/matches/live_scores_page.dart';
import '../pages/matches/match_detail_page.dart';
import '../pages/matches/match_schedule_page.dart';
import '../pages/news/afcon_news_detail_page.dart';
import '../pages/stadiums/stadium_map_page.dart';
import '../pages/teams/team_detail_page.dart';
import '../pages/teams/teams_list_page.dart';
import '../providers/afcon_match_provider.dart';
import '../providers/afcon_news_provider.dart';
import '../widgets/top_scorers_widget.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 📍 CHEMINS
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconPaths {
  static const String root = '/afcon';
  static const String matches = '/afcon/matches'; // ✅ AJOUT
  static const String live = '/afcon/live';
  static const String schedule = '/afcon/schedule';
  static const String bracket = '/afcon/bracket'; // ✅ AJOUT
  static const String teams = '/afcon/teams';
  static const String stadiums = '/afcon/stadiums';
  static const String scorers = '/afcon/scorers';

  static String match(String id) => '/afcon/match/$id';
  static String team(String id) => '/afcon/team/$id';
  static String group(String letter) => '/afcon/group/$letter';
  static String news(String id) => '/afcon/news/$id';
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌳 SCOPE RIVERPOD PARTAGÉ
// ═══════════════════════════════════════════════════════════════════════════

class AfconScope extends StatefulWidget {
  final Widget child;
  const AfconScope({super.key, required this.child});

  static final ProviderContainer container = ProviderContainer();
  static bool _bootstrapped = false;

  static Future<void> bootstrap() async {
    if (_bootstrapped) return;
    _bootstrapped = true;
    try {
      await Hive.initFlutter();
      if (!Hive.isBoxOpen('afcon_cache')) {
        await Hive.openBox<String>('afcon_cache');
      }
    } catch (_) {
      // Fallback mémoire automatique si Hive échoue.
    }
  }

  @override
  State<AfconScope> createState() => _AfconScopeState();
}

class _AfconScopeState extends State<AfconScope> {
  @override
  void initState() {
    super.initState();
    AfconScope.bootstrap();
  }

  @override
  Widget build(BuildContext context) {
    return UncontrolledProviderScope(
      container: AfconScope.container,
      child: widget.child,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧭 ROUTES
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconRouter {
  /// ✅ À étaler dans AppRouter : `...AfconRouter.routes`
  static List<RouteBase> get routes => <RouteBase>[
        GoRoute(
          path: AfconPaths.root,
          name: 'afcon',
          pageBuilder: (_, __) => _page(const AfconHomePage()),
          routes: <RouteBase>[
            // ✅ AJOUT : hub Matchs & Calendrier (charte claire pro)
            GoRoute(
              path: 'matches',
              name: 'afconMatches',
              pageBuilder: (_, __) => _page(const AfconMatchesPage()),
            ),
            GoRoute(
              path: 'live',
              name: 'afconLive',
              pageBuilder: (_, __) => _page(const LiveScoresPage()),
            ),
            GoRoute(
              path: 'schedule',
              name: 'afconSchedule',
              pageBuilder: (_, state) => _page(MatchSchedulePage(
                initialTeamId: state.uri.queryParameters['teamId'],
              )),
            ),
            // ✅ AJOUT : tableau final interactif
            GoRoute(
              path: 'bracket',
              name: 'afconBracket',
              pageBuilder: (_, state) => _page(BracketPage(
                initialTeamId: state.uri.queryParameters['teamId'],
              )),
            ),
            GoRoute(
              path: 'match/:matchId',
              name: 'afconMatch',
              pageBuilder: (_, state) => _page(
                MatchDetailPage(matchId: state.pathParameters['matchId']!),
              ),
            ),
            GoRoute(
              path: 'teams',
              name: 'afconTeams',
              pageBuilder: (_, __) => _page(const TeamsListPage()),
            ),
            GoRoute(
              path: 'team/:teamId',
              name: 'afconTeam',
              pageBuilder: (_, state) => _page(
                TeamDetailPage(teamId: state.pathParameters['teamId']!),
              ),
            ),
            GoRoute(
              path: 'group/:letter',
              name: 'afconGroup',
              pageBuilder: (_, state) => _page(GroupStandingsPage(
                letter: GroupLetter.parse(state.pathParameters['letter']) ??
                    GroupLetter.a,
              )),
            ),
            GoRoute(
              path: 'stadiums',
              name: 'afconStadiums',
              pageBuilder: (_, __) => _page(const StadiumMapPage()),
            ),
            GoRoute(
              path: 'scorers',
              name: 'afconScorers',
              pageBuilder: (_, __) => _page(const _AfconScorersPage()),
            ),
            GoRoute(
              path: 'news/:newsId',
              name: 'afconNews',
              pageBuilder: (_, state) {
                final extra = state.extra;
                if (extra is AfconNews) {
                  return _page(AfconNewsDetailPage(news: extra));
                }
                return _page(_AfconNewsLoader(
                  newsId: state.pathParameters['newsId']!,
                ));
              },
            ),
          ],
        ),
      ];

  static CustomTransitionPage<void> _page(Widget child) {
    return CustomTransitionPage<void>(
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      transitionsBuilder: (_, __, ___, c) => c,
      child: AfconScope(child: child),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🚀 NAVIGATION
// ═══════════════════════════════════════════════════════════════════════════

extension AfconNav on BuildContext {
  void openAfcon() => go(AfconPaths.root);
  void openAfconMatches() => go(AfconPaths.matches); // ✅ AJOUT
  void openAfconLive() => go(AfconPaths.live);
  void openAfconSchedule() => go(AfconPaths.schedule); // ✅ AJOUT
  void openAfconBracket() => go(AfconPaths.bracket); // ✅ AJOUT
  void openAfconTeams() => go(AfconPaths.teams);
  void openAfconStadiums() => go(AfconPaths.stadiums);
  void openAfconScorers() => go(AfconPaths.scorers);
  void openAfconMatch(String id) => go(AfconPaths.match(id));
  void openAfconTeam(String id) => go(AfconPaths.team(id));
  void openAfconGroup(GroupLetter l) => go(AfconPaths.group(l.code));
  void openAfconNews(AfconNews n) => go(AfconPaths.news(n.id), extra: n);
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚽ PAGE BUTEURS
// ═══════════════════════════════════════════════════════════════════════════

class _AfconScorersPage extends StatelessWidget {
  const _AfconScorersPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E21),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0E21),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Classement des buteurs',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AfconPaths.root),
        ),
      ),
      body: const TopScorersWidget(),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📰 RÉSOLUTION D'ARTICLE PAR ID (deep link sans extra)
// ═══════════════════════════════════════════════════════════════════════════

class _AfconNewsLoader extends ConsumerStatefulWidget {
  final String newsId;
  const _AfconNewsLoader({required this.newsId});

  @override
  ConsumerState<_AfconNewsLoader> createState() => _AfconNewsLoaderState();
}

class _AfconNewsLoaderState extends ConsumerState<_AfconNewsLoader> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final s = ref.read(afconNewsProvider);
      if (s.byId(widget.newsId) == null && !s.isLoading) {
        ref.read(afconNewsProvider.notifier).loadMore();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(afconNewsProvider);
    final news = s.byId(widget.newsId);

    if (news != null) return AfconNewsDetailPage(news: news);

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E21),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0E21),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AfconPaths.root),
        ),
      ),
      body: Center(
        child: s.isLoading
            ? const CircularProgressIndicator(color: Color(0xFFFFB800))
            : Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.article_outlined,
                        size: 64, color: Colors.white24),
                    const SizedBox(height: 16),
                    const Text(
                      'Article introuvable',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () =>
                          ref.read(afconNewsProvider.notifier).refresh(),
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
