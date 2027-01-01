// lib/models/hub_external_data.dart
import 'package:flutter/material.dart';

enum HubExternalKind {
  sports, currency, weather, earthquake, food, economy,
  ephemeris, space, sunrise, media, prayer, opportunities, news,
}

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

// ═══════════════════════════════════════════════════════════════════════════
// OPPORTUNITÉS B2B
// ═══════════════════════════════════════════════════════════════════════════
enum HubOpportunityType { tender, grant, job, event, b2b, funding }

enum HubOpportunitySource {
  tendersApi,
  grantsGov,
  samGov,
  ted,
  fundsForNGOs,
  openCorporates,
  eventbrite,
  meetup,
  worldBank,
}

class HubOpportunity {
  final String id;
  final HubOpportunityType type;
  final HubOpportunitySource source;
  final String title;
  final String description;
  final String organization;
  final String? logoUrl;
  final String? imageUrl;
  final String country;
  final String? city;
  final String? sector;
  final double? amount;
  final String? currency;
  final DateTime? deadline;
  final DateTime publishedAt;
  final String url;
  final Map<String, dynamic> metadata;

  const HubOpportunity({
    required this.id,
    required this.type,
    required this.source,
    required this.title,
    required this.description,
    required this.organization,
    this.logoUrl,
    this.imageUrl,
    required this.country,
    this.city,
    this.sector,
    this.amount,
    this.currency,
    this.deadline,
    required this.publishedAt,
    required this.url,
    this.metadata = const {},
  });

  String get typeLabel {
    switch (type) {
      case HubOpportunityType.tender:
        return 'Appel d\'offres';
      case HubOpportunityType.grant:
        return 'Subvention';
      case HubOpportunityType.job:
        return 'Emploi';
      case HubOpportunityType.event:
        return 'Événement';
      case HubOpportunityType.b2b:
        return 'B2B';
      case HubOpportunityType.funding:
        return 'Financement';
    }
  }

  IconData get typeIcon {
    switch (type) {
      case HubOpportunityType.tender:
        return Icons.gavel_rounded;
      case HubOpportunityType.grant:
        return Icons.volunteer_activism_rounded;
      case HubOpportunityType.job:
        return Icons.work_rounded;
      case HubOpportunityType.event:
        return Icons.event_rounded;
      case HubOpportunityType.b2b:
        return Icons.business_rounded;
      case HubOpportunityType.funding:
        return Icons.attach_money_rounded;
    }
  }

  Color get typeColor {
    switch (type) {
      case HubOpportunityType.tender:
        return const Color(0xFFD4AF37);
      case HubOpportunityType.grant:
        return const Color(0xFF16A34A);
      case HubOpportunityType.job:
        return const Color(0xFF2563EB);
      case HubOpportunityType.event:
        return const Color(0xFF9333EA);
      case HubOpportunityType.b2b:
        return const Color(0xFF0891B2);
      case HubOpportunityType.funding:
        return const Color(0xFFDC2626);
    }
  }

  String get sourceLabel {
    switch (source) {
      case HubOpportunitySource.tendersApi:
        return 'TendersAPI';
      case HubOpportunitySource.grantsGov:
        return 'Grants.gov';
      case HubOpportunitySource.samGov:
        return 'SAM.gov';
      case HubOpportunitySource.ted:
        return 'TED (UE)';
      case HubOpportunitySource.fundsForNGOs:
        return 'fundsforNGOs';
      case HubOpportunitySource.openCorporates:
        return 'OpenCorporates';
      case HubOpportunitySource.eventbrite:
        return 'Eventbrite';
      case HubOpportunitySource.meetup:
        return 'Meetup';
      case HubOpportunitySource.worldBank:
        return 'World Bank';
    }
  }

  String get deadlineLabel {
    if (deadline == null) return 'Pas de deadline';
    final now = DateTime.now();
    final diff = deadline!.difference(now);
    if (diff.isNegative) return 'Expiré';
    if (diff.inDays == 0) return 'Aujourd\'hui';
    if (diff.inDays == 1) return 'Demain';
    if (diff.inDays < 7) return 'Dans ${diff.inDays} jours';
    if (diff.inDays < 30) return 'Dans ${(diff.inDays / 7).floor()} semaines';
    return 'Dans ${(diff.inDays / 30).floor()} mois';
  }

  bool get isUrgent {
    if (deadline == null) return false;
    final diff = deadline!.difference(DateTime.now());
    return !diff.isNegative && diff.inDays <= 7;
  }

  String? get amountLabel {
    if (amount == null) return null;
    final formatted = amount! >= 1000000
        ? '${(amount! / 1000000).toStringAsFixed(1)}M'
        : amount! >= 1000
            ? '${(amount! / 1000).toStringAsFixed(0)}K'
            : amount!.toStringAsFixed(0);
    return '$formatted ${currency ?? 'USD'}';
  }
}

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
  final List<HubOpportunity> opportunities;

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
    this.opportunities = const [],
  });
}
