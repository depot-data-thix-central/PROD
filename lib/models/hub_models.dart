// lib/models/hub_models.dart
// Modèles complémentaires pour le Hub THIX — réutilise Country de africa_core.dart
import 'package:flutter/material.dart';

// ═══════════════════════════════════════════════════════════════════════════
// AUTHORITY (wrapper simple pour le Mix)
// ═══════════════════════════════════════════════════════════════════════════
class Authority {
  final String id;
  final String name;
  final String title;
  final String photoUrl;
  final String? country;

  const Authority({
    required this.id,
    required this.name,
    required this.title,
    this.photoUrl = '',
    this.country,
  });

  factory Authority.fromJson(Map<String, dynamic> j) => Authority(
    id: '${j['id']}',
    name: '${j['name'] ?? ''}',
    title: '${j['title'] ?? j['category'] ?? ''}',
    photoUrl: '${j['image_url'] ?? j['imageUrl'] ?? j['photo_url'] ?? ''}',
    country: j['country']?.toString(),
  );
}

// ═══════════════════════════════════════════════════════════════════════════
// THIDIA VIDEO (modèle léger)
// ═══════════════════════════════════════════════════════════════════════════
class ThidiaVideo {
  final String id;
  final String title;
  final String thumbnailUrl;
  final String videoUrl;
  final int viewCount;

  const ThidiaVideo({
    required this.id,
    required this.title,
    this.thumbnailUrl = '',
    this.videoUrl = '',
    this.viewCount = 0,
  });

  factory ThidiaVideo.fromJson(Map<String, dynamic> j) => ThidiaVideo(
    id: '${j['id']}',
    title: '${j['title'] ?? 'Vidéo'}',
    thumbnailUrl: '${j['cover_url'] ?? ''}',
    videoUrl: '${j['video_url'] ?? ''}',
    viewCount: (j['view_count'] as num?)?.toInt() ?? 0,
  );
}

// ═══════════════════════════════════════════════════════════════════════════
// APIs EXTERNES — Modèles légers
// ═══════════════════════════════════════════════════════════════════════════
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
}

class HubExchangeRate {
  final String base;
  final Map<String, double> rates;
  final DateTime date;
  final String source;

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
}

class HubEconomyIndicator {
  final String countryCode;
  final String countryName;
  final String indicator;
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
  final List<String> pages;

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
  final String? url;
  final String? hdUrl;
  final String mediaType;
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

enum HubMediaKind { anime, book, tvShow }

class HubMediaItem {
  final String id;
  final HubMediaKind kind;
  final String title;
  final String? imageUrl;
  final String? subtitle;
  final double? score;
  final String source;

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

class HubFoodProduct {
  final String barcode;
  final String name;
  final String? brand;
  final String? imageUrl;
  final String? nutriScore;
  final int? novaGroup;

  const HubFoodProduct({
    required this.barcode,
    required this.name,
    this.brand,
    this.imageUrl,
    this.nutriScore,
    this.novaGroup,
  });
}

enum HubExternalKind {
  sports, currency, weather, earthquake, food, economy,
  ephemeris, space, sunrise, media, prayer, opportunities, news,
}

class HubExternalCard {
  final String id;
  final HubExternalKind kind;
  final String title;
  final String? subtitle;
  final String? description;
  final String? imageUrl;
  final String? iconEmoji;
  final Color accentColor;
  final String? primaryValue;
  final String? ctaLabel;
  final String? ctaRoute;
  final String source;
  final DateTime? timestamp;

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
    this.ctaLabel,
    this.ctaRoute,
    required this.source,
    this.timestamp,
  });
}

/// Agrégat de toutes les données externes.
class HubExternalSnapshot {
  final List<HubMatch> matches;
  final HubExchangeRate? exchange;
  final List<HubEarthquake> earthquakes;
  final List<HubEconomyIndicator> economy;
  final HubEphemeris? ephemeris;
  final HubNasaApod? apod;
  final HubSunriseSunset? sunrise;
  final List<HubMediaItem> media;
  final HubPrayerTimes? prayers;
  final DateTime? fetchedAt;

  const HubExternalSnapshot({
    this.matches = const [],
    this.exchange,
    this.earthquakes = const [],
    this.economy = const [],
    this.ephemeris,
    this.apod,
    this.sunrise,
    this.media = const [],
    this.prayers,
    this.fetchedAt,
  });
}
