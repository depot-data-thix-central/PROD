// lib/models/hub_external_data.dart
// Modèles unifiés pour les 15+ APIs externes.
// Chaque modèle est léger et immutable.

import 'package:flutter/material.dart';

/// Catégorisation de toutes les cartes externes.
enum HubExternalKind {
  sports,       // TheSportsDB
  currency,     // Frankfurter + fawazahmed0
  weather,      // Open-Meteo (déjà existant)
  earthquake,   // USGS
  food,         // Open Food Facts + TheMealDB
  economy,      // World Bank
  ephemeris,    // Wikimedia On this day
  space,        // NASA APOD
  sunrise,      // Sunrise-Sunset
  media,        // Jikan (anime) + Open Library (livres) + TVmaze
  prayer,       // Aladhan
  opportunities,// TendersAPI / Grants / SAM / TED
  news,         // RSS
}

/// Modèle universel pour toute carte externe.
/// Regroupe les champs communs à toutes les sources.
class HubExternalCard {
  final String id;
  final HubExternalKind kind;
  final String title;
  final String? subtitle;
  final String? description;
  final String? imageUrl;
  final String? iconEmoji; // 🌍 🏆 🌙 🍲 etc.
  final Color accentColor;
  final String? primaryValue; // "32°C", "1 USD = 2 850 CDF", "M4.5"
  final String? secondaryValue;
  final String? ctaLabel;
  final String? ctaRoute;
  final String source; // "TheSportsDB", "NASA", etc.
  final DateTime? timestamp;
  final Map<String, dynamic> metadata;

  const HubExternalCard({
    required this.id,
    required this.kind,
    required this.title,
    this.subtitle,
    this.description,
    this.imageUrl,
    this.iconEmoji,
    required this.accentColor,
    this.primaryValue,
    this.secondaryValue,
    this.ctaLabel,
    this.ctaRoute,
    required this.source,
    this.timestamp,
    this.metadata = const {},
  });
}

// ═══════════════════════════════════════════════════════════════
// TYPES SPÉCIALISÉS
// ═══════════════════════════════════════════════════════════════

class HubMatch {
  final String id;
  final String league;
  final String homeTeam;
  final String awayTeam;
  final String? homeLogo;
  final String? awayLogo;
  final DateTime kickoff;
  final String? homeScore;
  final String? awayScore;
  final bool isLive;

  const HubMatch({
    required this.id,
    required this.league,
    required this.homeTeam,
    required this.awayTeam,
    this.homeLogo,
    this.awayLogo,
    required this.kickoff,
    this.homeScore,
    this.awayScore,
    this.isLive = false,
  });

  String get scoreLine =>
      homeScore != null && awayScore != null ? '$homeScore - $awayScore' : 'VS';
}

class HubExchangeRate {
  final String base;
  final Map<String, double> rates;
  final DateTime date;
  final String source; // 'frankfurter' | 'fawazahmed0'

  const HubExchangeRate({
    required this.base,
    required this.rates,
    required this.date,
    required this.source,
  });

  double? rate(String code) => rates[code.toUpperCase()];
}

class HubEarthquake {
  final String id;
  final double magnitude;
  final double latitude;
  final double longitude;
  final double depthKm;
  final String place;
  final DateTime time;
  final String? url;

  const HubEarthquake({
    required this.id,
    required this.magnitude,
    required this.latitude,
    required this.longitude,
    required this.depthKm,
    required this.place,
    required this.time,
    this.url,
  });

  bool get isSignificant => magnitude >= 4.5;
  bool get isMinor => magnitude >= 2.5 && magnitude < 4.5;
}

class HubFoodProduct {
  final String barcode;
  final String name;
  final String? brand;
  final String? imageUrl;
  final String? nutriScore; // A/B/C/D/E
  final int? novaGroup;    // 1..4
  final List<String> allergens;

  const HubFoodProduct({
    required this.barcode,
    required this.name,
    this.brand,
    this.imageUrl,
    this.nutriScore,
    this.novaGroup,
    this.allergens = const [],
  });
}

class HubEconomyIndicator {
  final String countryCode;
  final String countryName;
  final String indicator; // 'gdp', 'inflation', 'growth'
  final double value;
  final int year;

  const HubEconomyIndicator({
    required this.countryCode,
    required this.countryName,
    required this.indicator,
    required this.value,
    required this.year,
  });
}

class HubEphemerisEvent {
  final int year;
  final String title;
  final String? description;
  final String? imageUrl;
  final List<String> pages; // liens Wikipedia

  const HubEphemerisEvent({
    required this.year,
    required this.title,
    this.description,
    this.imageUrl,
    this.pages = const [],
  });
}

class HubEphemeris {
  final int day;
  final int month;
  final List<HubEphemerisEvent> events;
  final List<HubEphemerisEvent> births;

  const HubEphemeris({
    required this.day,
    required this.month,
    this.events = const [],
    this.births = const [],
  });
}

class HubNasaApod {
  final String title;
  final String explanation;
  final String? url;        // image ou video
  final String? hdUrl;
  final String mediaType;   // 'image' | 'video'
  final DateTime date;

  const HubNasaApod({
    required this.title,
    required this.explanation,
    this.url,
    this.hdUrl,
    required this.mediaType,
    required this.date,
  });
}

class HubSunriseSunset {
  final DateTime sunrise;
  final DateTime sunset;
  final Duration dayLength;

  const HubSunriseSunset({
    required this.sunrise,
    required this.sunset,
    required this.dayLength,
  });
}

class HubMediaItem {
  final String id;
  final HubMediaKind kind;
  final String title;
  final String? imageUrl;
  final String? subtitle;
  final double? score;
  final String source; // 'jikan' | 'openlibrary' | 'tvmaze'

  const HubMediaItem({
    required this.id,
    required this.kind,
    required this.title,
    this.imageUrl,
    this.subtitle,
    this.score,
    required this.source,
  });
}

enum HubMediaKind { anime, book, tvShow }

class HubPrayerTimes {
  final DateTime date;
  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;

  const HubPrayerTimes({
    required this.date,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });
}

/// B2B : appels d'offres, subventions, marchés publics.
enum HubOpportunityType { tender, grant, contract, b2b }

enum HubOpportunitySourceApi {
  tendersApi, grantsGov, samGov, ted, fundsForNGOs, openCorporates
}

class HubOpportunity {
  final String id;
  final HubOpportunityType type;
  final HubOpportunitySourceApi source;
  final String title;
  final String description;
  final String organization;
  final String country;
  final String? sector;
  final double? amount;
  final String? currency;
  final DateTime? deadline;
  final String url;

  const HubOpportunity({
    required this.id,
    required this.type,
    required this.source,
    required this.title,
    required this.description,
    required this.organization,
    required this.country,
    this.sector,
    this.amount,
    this.currency,
    this.deadline,
    required this.url,
  });

  bool get isUrgent {
    if (deadline == null) return false;
    final diff = deadline!.difference(DateTime.now());
    return !diff.isNegative && diff.inDays <= 7;
  }

  String get deadlineLabel {
    if (deadline == null) return 'Sans limite';
    final d = deadline!.difference(DateTime.now());
    if (d.isNegative) return 'Expiré';
    if (d.inDays == 0) return "Aujourd'hui";
    if (d.inDays < 7) return 'Dans ${d.inDays} j';
    if (d.inDays < 30) return 'Dans ${(d.inDays / 7).floor()} sem.';
    return 'Dans ${(d.inDays / 30).floor} mois';
  }
}

/// Agrégat de toutes les données externes — utilisé par le Mix.
class HubExternalSnapshot {
  final List<HubExternalCard> cards;
  final List<HubMatch> matches;
  final List<HubOpportunity> opportunities;
  final HubExchangeRate? exchange;
  final List<HubEarthquake> earthquakes;
  final HubEphemeris? ephemeris;
  final HubNasaApod? apod;
  final HubSunriseSunset? sunrise;
  final HubPrayerTimes? prayers;
  final List<HubMediaItem> media;
  final List<HubEconomyIndicator> economy;
  final DateTime fetchedAt;

  const HubExternalSnapshot({
    this.cards = const [],
    this.matches = const [],
    this.opportunities = const [],
    this.exchange,
    this.earthquakes = const [],
    this.ephemeris,
    this.apod,
    this.sunrise,
    this.prayers,
    this.media = const [],
    this.economy = const [],
    required this.fetchedAt,
  });

  static const empty = HubExternalSnapshot(fetchedAt: null);
}
