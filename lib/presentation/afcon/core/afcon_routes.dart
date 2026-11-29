// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/core/afcon_routes.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🧭 NAVIGATION CAN 2027 — Routes nommées typées
// ─ Chemins centralisés, arguments typés (zéro Map<String,dynamic> fragile)
// ─ Générateur onGenerateRoute branché sur MaterialApp
// ─ Helpers de navigation sans BuildContext requis pour les arguments
// ─ Transitions Material par défaut, hero tags partagés
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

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

// ═══════════════════════════════════════════════════════════════════════════
// 📍 CHEMINS
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconRoutes {
  static const String home = '/afcon';
  static const String liveScores = '/afcon/live';
  static const String schedule = '/afcon/schedule';
  static const String matchDetail = '/afcon/match';
  static const String groups = '/afcon/groups';
  static const String groupStandings = '/afcon/group';
  static const String teams = '/afcon/teams';
  static const String teamDetail = '/afcon/team';
  static const String stadiums = '/afcon/stadiums';
  static const String newsDetail = '/afcon/news';

  /// Hero tags partagés entre les pages.
  static String matchHero(String matchId) => 'match_$matchId';
  static String teamHero(String teamId) => 'team_$teamId';
  static String playerHero(String playerId) => 'player_$playerId';
}

// ═══════════════════════════════════════════════════════════════════════════
// 📦 ARGUMENTS TYPÉS
// ═══════════════════════════════════════════════════════════════════════════

@immutable
class MatchDetailArgs {
  final String matchId;
  const MatchDetailArgs(this.matchId);
}

@immutable
class GroupStandingsArgs {
  final GroupLetter letter;
  const GroupStandingsArgs(this.letter);
}

@immutable
class TeamDetailArgs {
  final String teamId;
  const TeamDetailArgs(this.teamId);
}

@immutable
class ScheduleArgs {
  final String? initialTeamId;
  const ScheduleArgs({this.initialTeamId});
}

@immutable
class NewsDetailArgs {
  final AfconNews news;
  const NewsDetailArgs(this.news);
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧭 GÉNÉRATEUR DE ROUTES
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconRouter {
  /// À brancher sur `MaterialApp(onGenerateRoute: AfconRouter.onGenerateRoute)`.
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AfconRoutes.home:
        return _material(const AfconHomePage(), settings);

      case AfconRoutes.liveScores:
        return _material(const LiveScoresPage(), settings);

      case AfconRoutes.schedule:
        final args = settings.arguments as ScheduleArgs?;
        return _material(
          MatchSchedulePage(initialTeamId: args?.initialTeamId),
          settings,
        );

      case AfconRoutes.matchDetail:
        final args = settings.arguments;
        if (args is! MatchDetailArgs) return _notFound(settings);
        return _material(MatchDetailPage(matchId: args.matchId), settings);

      case AfconRoutes.groupStandings:
        final args = settings.arguments;
        if (args is! GroupStandingsArgs) return _notFound(settings);
        return _material(GroupStandingsPage(letter: args.letter), settings);

      case AfconRoutes.teams:
        return _material(const TeamsListPage(), settings);

      case AfconRoutes.teamDetail:
        final args = settings.arguments;
        if (args is! TeamDetailArgs) return _notFound(settings);
        return _material(TeamDetailPage(teamId: args.teamId), settings);

      case AfconRoutes.stadiums:
        return _material(const StadiumMapPage(), settings);

      case AfconRoutes.newsDetail:
        final args = settings.arguments;
        if (args is! NewsDetailArgs) return _notFound(settings);
        return _material(AfconNewsDetailPage(news: args.news), settings);

      default:
        return null;
    }
  }

  static MaterialPageRoute<dynamic> _material(
    Widget page,
    RouteSettings settings,
  ) {
    return MaterialPageRoute<dynamic>(builder: (_) => page, settings: settings);
  }

  static Route<dynamic> _notFound(RouteSettings settings) {
    return MaterialPageRoute<dynamic>(
      settings: settings,
      builder: (_) => const _AfconNotFoundPage(),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🚀 HELPERS DE NAVIGATION
// ═══════════════════════════════════════════════════════════════════════════

/// Navigation typée, sans reconstruire les arguments à la main.
extension AfconNav on BuildContext {
  Future<T?> pushAfcon<T extends Object?>(String route, {Object? args}) =>
      Navigator.of(this).pushNamed<T>(route, arguments: args);

  Future<T?> pushReplaceAfcon<T extends Object?, TO extends Object?>(
    String route, {
    Object? args,
  }) =>
      Navigator.of(this)
          .pushReplacementNamed<T, TO>(route, arguments: args);

  void popAfcon<T extends Object?>([T? result]) =>
      Navigator.of(this).pop(result);

  // ─── Raccourcis métier ───

  Future<void> openMatch(String matchId) =>
      pushAfcon(AfconRoutes.matchDetail, args: MatchDetailArgs(matchId));

  Future<void> openTeam(String teamId) =>
      pushAfcon(AfconRoutes.teamDetail, args: TeamDetailArgs(teamId));

  Future<void> openGroup(GroupLetter letter) =>
      pushAfcon(AfconRoutes.groupStandings, args: GroupStandingsArgs(letter));

  Future<void> openNews(AfconNews news) =>
      pushAfcon(AfconRoutes.newsDetail, args: NewsDetailArgs(news));

  Future<void> openSchedule({String? teamId}) => pushAfcon(
        AfconRoutes.schedule,
        args: teamId == null ? null : ScheduleArgs(initialTeamId: teamId),
      );

  Future<void> openLiveScores() => pushAfcon(AfconRoutes.liveScores);
  Future<void> openTeams() => pushAfcon(AfconRoutes.teams);
  Future<void> openStadiums() => pushAfcon(AfconRoutes.stadiums);
  Future<void> openHome() => pushAfcon(AfconRoutes.home);
}

// ═══════════════════════════════════════════════════════════════════════════
// 🚫 PAGE 404 INTERNE
// ═══════════════════════════════════════════════════════════════════════════

class _AfconNotFoundPage extends StatelessWidget {
  const _AfconNotFoundPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E21),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0E21),
        elevation: 0,
        title: const Text('CAN 2027',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.explore_off, size: 72, color: Colors.white24),
              const SizedBox(height: 20),
              const Text(
                'Page introuvable',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Cette destination n\'existe pas dans le module CAN 2027.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54, fontSize: 14),
              ),
              const SizedBox(height: 28),
              ElevatedButton.icon(
                onPressed: () => context.openHome(),
                icon: const Icon(Icons.home, size: 18),
                label: const Text('Retour à l\'accueil'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
