// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/core/afcon_constants.dart
// ═══════════════════════════════════════════════════════════════════════════
// 📐 CONSTANTES CAN 2027 — Kenya 🇰🇪 · Ouganda 🇺🇬 · Tanzanie 🇹🇿
// ─ Dates officielles, format de la compétition, pays hôtes
// ─ Endpoints API & clés de cache centralisés
// ─ Échelles de layout : espacements, rayons, breakpoints responsive
// ─ Durées d'animation normalisées
// ─ Bornes de sécurité (scores, longueurs de texte)
// ─ Toute valeur magique de l'app doit vivre ici
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

import '../models/afcon_models.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🏆 LE TOURNOI
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconTournament {
  static const String name = "Coupe d'Afrique des Nations";
  static const String shortName = 'CAN 2027';
  static const int edition = 36;
  static const int year = 2027;

  /// Calendrier officiel (bornes larges couvrant toute la compétition).
  static final DateTime startDate = DateTime(2027, 6, 9);
  static final DateTime finalDate = DateTime(2027, 7, 7);
  static final DateTime endDate = DateTime(2027, 7, 7, 23, 59);

  /// Format : 24 sélections, 8 poules de 3.
  static const int totalTeams = 24;
  static const int groupCount = 8;
  static const int teamsPerGroup = 3;
  static const int totalMatches = 52;
  static const int squadSize = 26;

  /// Qualification : top 2 de poule + 4 meilleurs troisièmes.
  static const int directQualificationPerGroup = 2;
  static const int bestThirdSlots = 4;

  /// Compte à rebours vers la finale.
  static Duration get timeUntilFinal => finalDate.difference(DateTime.now());

  static bool get isOngoing {
    final now = DateTime.now();
    return now.isAfter(startDate) && now.isBefore(endDate);
  }

  static bool get isUpcoming => DateTime.now().isBefore(startDate);
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌍 PAYS HÔTES
// ═══════════════════════════════════════════════════════════════════════════

@immutable
class AfconHostInfo {
  final AfconCountry country;
  final String flag;
  final String capital;
  final List<String> hostCities;

  const AfconHostInfo({
    required this.country,
    required this.flag,
    required this.capital,
    required this.hostCities,
  });
}

abstract final class AfconHosts {
  static const AfconHostInfo kenya = AfconHostInfo(
    country: AfconCountry.kenya,
    flag: '🇰🇪',
    capital: 'Nairobi',
    hostCities: ['Nairobi', 'Mombasa'],
  );

  static const AfconHostInfo uganda = AfconHostInfo(
    country: AfconCountry.uganda,
    flag: '🇺🇬',
    capital: 'Kampala',
    hostCities: ['Kampala', 'Entebbe'],
  );

  static const AfconHostInfo tanzania = AfconHostInfo(
    country: AfconCountry.tanzania,
    flag: '🇹🇿',
    capital: 'Dodoma',
    hostCities: ['Dar es Salaam', 'Arusha', 'Zanzibar'],
  );

  static const List<AfconHostInfo> all = [kenya, uganda, tanzania];

  static AfconHostInfo? forCountry(AfconCountry country) {
    for (final host in all) {
      if (host.country == country) return host;
    }
    return null;
  }

  static bool isHost(AfconCountry country) => forCountry(country) != null;

  /// Résumé compact pour les en-têtes : « Kenya 🇰🇪 • Ouganda 🇺🇬 • Tanzanie 🇹🇿 ».
  static String get summaryLine =>
      all.map((h) => '${h.capital.split(' ').first} ${h.flag}').join(' • ');
}

// ═══════════════════════════════════════════════════════════════════════════
// 📡 API & CACHE
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconApiEndpoints {
  static const String matches = '/matches';
  static const String matchDetails = '/matches/{id}/details';
  static const String matchFollow = '/matches/{id}/follow';
  static const String teams = '/teams';
  static const String teamDetails = '/teams/{id}';
  static const String topPlayers = '/players/top';
  static const String groups = '/groups';
  static const String stadiums = '/stadiums';
  static const String news = '/news';
  static const String newsDetails = '/news/{id}';
  static const String newsLike = '/news/{id}/like';
  static const String newsUnlike = '/news/{id}/unlike';
  static const String newsComments = '/news/{id}/comments';
  static const String predictions = '/predictions';

  static String path(String template, String id) =>
      template.replaceAll('{id}', Uri.encodeComponent(id));
}

abstract final class AfconCacheKeys {
  static const String boxData = 'afcon_cache';
  static const String boxMeta = 'afcon_cache_meta';
  static const String boxPrefs = 'afcon_prefs';

  static const String prefLiked = 'afcon_news_liked';
  static const String prefBookmarked = 'afcon_news_bookmarked';
  static const String prefRead = 'afcon_news_read';
  static const String prefComments = 'afcon_news_comments';
  static const String prefFavoriteTeams = 'afcon_favorite_teams';
  static const String prefFavoritePlayers = 'afcon_favorite_players';
  static const String prefFollowedMatches = 'afcon_followed_matches';
  static const String prefFontSizeIndex = 'afcon_font_size_index';

  static const String tagMatches = 'matches';
  static const String tagTeams = 'teams';
  static const String tagGroups = 'groups';
  static const String tagStadiums = 'stadiums';
  static const String tagNews = 'news';
  static const String tagPlayers = 'players';
}

// ═══════════════════════════════════════════════════════════════════════════
// 📏 LAYOUT & ESPACEMENTS
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  static const double pagePadding = 16;
}

abstract final class AfconRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double pill = 999;

  static const BorderRadius card = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius button = BorderRadius.all(Radius.circular(md));
  static const BorderRadius sheet =
      BorderRadius.vertical(top: Radius.circular(xl));
}

/// Breakpoints responsive.
abstract final class AfconBreakpoints {
  static const double phone = 0;
  static const double tablet = 600;
  static const double desktop = 900;
  static const double wide = 1200;

  static bool isPhone(double width) => width < tablet;
  static bool isTablet(double width) => width >= tablet && width < desktop;
  static bool isDesktop(double width) => width >= desktop;

  /// Nombre de colonnes de la grille d'équipes selon la largeur.
  static int teamGridColumns(double width) {
    if (width >= wide) return 4;
    if (width >= desktop) return 3;
    return 2;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ⏱️ ANIMATIONS
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconDurations {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 400);
  static const Duration livePulse = Duration(milliseconds: 1400);
  static const Duration carouselAutoPlay = Duration(seconds: 6);
  static const Duration tickerLoop = Duration(seconds: 26);
  static const Duration skeletonShimmer = Duration(milliseconds: 1300);

  static const Curve curve = Curves.easeOutCubic;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔒 BORNES DE SÉCURITÉ
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconLimits {
  static const int maxScore = 20;
  static const int maxPredictionScore = 15;
  static const int maxCommentLength = 500;
  static const int minCommentLength = 3;
  static const int maxTitleLength = 220;
  static const int maxNameLength = 80;
  static const int maxTagLength = 40;
  static const int maxSearchLength = 60;

  static const Duration commentCooldown = Duration(seconds: 15);
  static const Duration searchDebounce = Duration(milliseconds: 250);

  static const int pageSizeMatches = 20;
  static const int pageSizeNews = 6;
  static const int pageSizeComments = 20;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔤 TYPOGRAPHIE
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconType {
  static const double caption = 10;
  static const double label = 11;
  static const double body = 13;
  static const double bodyLarge = 14;
  static const double subtitle = 15;
  static const double title = 17;
  static const double headline = 20;
  static const double display = 26;
  static const double score = 32;

  /// Tailles de police du mode lecture (articles).
  static const List<double> articleSizes = [14, 16, 18, 20, 22];
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏷️ LIBELLÉS DE PHASE (source unique)
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconLabels {
  static String stage(CompetitionStage stage) {
    switch (stage) {
      case CompetitionStage.groupStage:
        return 'Phase de groupes';
      case CompetitionStage.roundOf16:
        return '8èmes de finale';
      case CompetitionStage.quarterFinal:
        return 'Quarts de finale';
      case CompetitionStage.semiFinal:
        return 'Demi-finales';
      case CompetitionStage.thirdPlace:
        return 'Match pour la 3ᵉ place';
      case CompetitionStage.finalMatch:
        return 'Finale';
    }
  }

  static String stageShort(CompetitionStage stage) {
    switch (stage) {
      case CompetitionStage.groupStage:
        return 'Groupes';
      case CompetitionStage.roundOf16:
        return '8èmes';
      case CompetitionStage.quarterFinal:
        return 'Quarts';
      case CompetitionStage.semiFinal:
        return 'Demies';
      case CompetitionStage.thirdPlace:
        return '3ᵉ place';
      case CompetitionStage.finalMatch:
        return 'Finale';
    }
  }

  static String position(PlayerPosition position) {
    switch (position) {
      case PlayerPosition.goalkeeper:
        return 'Gardien';
      case PlayerPosition.defender:
        return 'Défenseur';
      case PlayerPosition.midfielder:
        return 'Milieu';
      case PlayerPosition.forward:
        return 'Attaquant';
    }
  }
}
