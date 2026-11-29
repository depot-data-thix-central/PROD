// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/core/afcon_routes.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🧭 ROUTES CAN 2027 — Compatible go_router (spread dans AppRouter)
// ─ AfconRouter.routes : List<RouteBase> à étaler dans app_router.dart
// ─ ProviderScope partagé : état Riverpod conservé entre toutes les pages
// ─ Deep links : /afcon/match/:id, /afcon/team/:id, /afcon/group/:letter
// ─ Aucune dépendance circulaire avec app_router.dart
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/afcon_models.dart';
import '../pages/afcon_home_page.dart';
import '../pages/groups/group_standings_page.dart';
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
  static const String live = '/afcon/live';
  static const String schedule = '/afcon/schedule';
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

/// Toutes les pages Afcon partagent le même [ProviderContainer].
/// Sans ce wrapper, `ref.watch(afconNotifierProvider)` lèverait une erreur
/// puisque l'app hôte utilise `package:provider` et non Riverpod.
class AfconScope extends StatefulWidget {
  final Widget child;
  const AfconScope({super.key, required this.child});

  /// Container unique, vivant pour toute la durée de l'app.
  static final ProviderContainer container = ProviderContainer();

  static bool _bootstrapped = false;

  /// À appeler au démarrage de l'app (optionnel mais recommandé).
  static Future<void> bootstrap() async {
    if (_bootstrapped) return;
    _bootstrapped = true;
    try {
      await Hive.initFlutter();
      if (!Hive.isBoxOpen('afcon_cache')) {
        await Hive.openBox<String>('afcon_cache');
      }
    } catch (_) {
      // Le cache bascule automatiquement en mémoire si Hive échoue.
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
  /// À étaler dans `AppRouter.create(...)` : `...AfconRouter.routes`
  static List<RouteBase> get routes => [
        GoRoute(
          path: AfconPaths.root,
          name: 'afcon',
          pageBuilder: (_, __) => _page(const AfconHomePage()),
          routes: [
            // ─── Matchs ───
            GoRoute(
              path: 'live',
              name: 'afconLive',
              pageBuilder: (_, __) => _page(const LiveScoresPage()),
            ),
            GoRoute(
              path: 'schedule',
              name: 'afconSchedule',
              pageBuilder: (_, state) => _page(
                MatchSchedulePage(
                  initialTeamId: state.uri.queryParameters['teamId'],
                ),
              ),
            ),
            GoRoute(
              path: 'match/:matchId',
              name: 'afconMatch',
              pageBuilder: (_, state) => _page(
                MatchDetailPage(matchId: state.pathParameters['matchId']!),
              ),
            ),

            // ─── Équipes ───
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

            // ─── Groupes ───
            GoRoute(
              path: 'group/:letter',
              name: 'afconGroup',
              pageBuilder: (_, state) {
                final letter =
                    GroupLetter.parse(state.pathParameters['letter']) ??
                        GroupLetter.a;
                return _page(GroupStandingsPage(letter: letter));
              },
            ),

            // ─── Stades ───
            GoRoute(
              path: 'stadiums',
              name: 'afconStadiums',
              pageBuilder: (_, __) => _page(const StadiumMapPage()),
            ),

            // ─── Buteurs ───
            GoRoute(
              path: 'scorers',
              name: 'afconScorers',
              pageBuilder: (_, __) => _page(const _AfconScorersPage()),
            ),

            // ─── Actualité ───
            GoRoute(
              path: 'news/:newsId',
              name: 'afconNews',
              pageBuilder: (_, state) {
                final extra = state.extra;
                if (extra is AfconNews) {
                  return _page(AfconNewsDetailPage(news: extra));
                }
                return _page(
                  _AfconNewsLoader(newsId: state.pathParameters['newsId']!),
                );
              },
            ),
          ],
        ),
      ];

  /// Transition instantanée + scope Riverpod, sans dépendre de app_router.
  static CustomTransitionPage<void> _page(Widget child) {
    return CustomTransitionPage<void>(
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      child: AfconScope(child: child),
      transitionsBuilder: (_, __, ___, child) => child,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🚀 HELPERS DE NAVIGATION
// ═══════════════════════════════════════════════════════════════════════════

extension AfconNav on BuildContext {
  void openAfcon() => go(AfconPaths.root);
  void openAfconLive() => go(AfconPaths.live);
  void openAfconTeams() => go(AfconPaths.teams);
  void openAfconStadiums() => go(AfconPaths.stadiums);
  void openAfconScorers() => go(AfconPaths.scorers);

  void openAfconMatch(String matchId) => go(AfconPaths.match(matchId));
  void openAfconTeam(String teamId) => go(AfconPaths.team(teamId));
  void openAfconGroup(GroupLetter letter) =>
      go(AfconPaths.group(letter.code));
  void openAfconSchedule({String? teamId}) => go(
        teamId == null
            ? AfconPaths.schedule
            : '${AfconPaths.schedule}?teamId=${Uri.encodeComponent(teamId)}',
      );

  /// Passe l'objet article en `extra` pour un affichage instantané.
  void openAfconNews(AfconNews news) =>
      go(AfconPaths.news(news.id), extra: news);
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚽ PAGE BUTEURS (wrapper du widget)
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
          onPressed: () => context.popOrGo(AfconPaths.root),
        ),
      ),
      body: const TopScorersWidget(),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📰 RÉSOLUTION D'ARTICLE PAR ID (deep link sans `extra`)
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
      final state = ref.read(afconNewsProvider);
      if (state.byId(widget.newsId) == null && !state.isLoading) {
        ref.read(afconNewsProvider.notifier).loadMore();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(afconNewsProvider);
    final news = state.byId(widget.newsId);

    if (news != null) {
      return AfconNewsDetailPage(news: news);
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E21),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0E21),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.popOrGo(AfconPaths.root),
        ),
      ),
      body: Center(
        child: state.isLoading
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
                    const SizedBox(height: 8),
                    const Text(
                      'Cet article n\'est pas disponible ou a été retiré.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54, fontSize: 13),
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

// ═══════════════════════════════════════════════════════════════════════════
// 🔙 HELPER RETOUR (local, évite la dépendance à app_router.dart)
// ═══════════════════════════════════════════════════════════════════════════

extension _AfconBack on BuildContext {
  void popOrGo(String fallback) {
    final router = GoRouter.of(this);
    if (router.canPop()) {
      router.pop();
    } else {
      router.go(fallback);
    }
  }
}
