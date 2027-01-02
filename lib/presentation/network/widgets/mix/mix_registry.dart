//lib/presentation/network/widgets/mix/mix_registry.dart
import 'package:flutter/material.dart';
import 'package:thix_id/features/network/presentation/providers/mix_engine.dart';
import 'mix_extra_bands.dart';
import 'mix_external_bands.dart';
import 'mix_service_cards.dart';
import 'mix_discovery_bands.dart';

/// Specs des cartes ambiantes : max 3 (SOS 2), gap pour éviter les doublons proches.
List<MixSpec> ambientSpecs(dynamic prefs) {
  const s = [
    MixSpec('weather', weight: 12), MixSpec('currency', weight: 8), MixSpec('matches', weight: 12),
    MixSpec('prayer', weight: 10), MixSpec('sun', weight: 8), MixSpec('economy', weight: 8),
    MixSpec('recipe', weight: 8), MixSpec('menu', weight: 8), MixSpec('quote', weight: 12),
    MixSpec('verse', weight: 10), MixSpec('story', weight: 10, sizes: [MixSize.large, MixSize.normal]),
    MixSpec('country', weight: 10, sizes: [MixSize.large, MixSize.normal]),
    MixSpec('culture', weight: 8), MixSpec('stats', weight: 8),
    MixSpec('authorities_world', weight: 8), MixSpec('jobs', weight: 10),
    MixSpec('air', weight: 6), MixSpec('holidays', weight: 5), MixSpec('quiz', weight: 8),
    MixSpec('joke', weight: 6), MixSpec('iss', weight: 5), MixSpec('crypto', weight: 6),
    MixSpec('tech', weight: 6), MixSpec('ephemeris', weight: 6), MixSpec('nasa', weight: 6, sizes: [MixSize.large, MixSize.normal]),
    MixSpec('earthquake', weight: 5), MixSpec('media', weight: 6),
    MixSpec('sos', weight: 6, max: 2, sizes: [MixSize.compact]),
    MixSpec('money', weight: 6), MixSpec('vault', weight: 5),
  ];
  return s.where((e) => !prefs.isMuted(e.id)).toList();
}

Widget buildAmbient(BuildContext c, MixSlot slot) {
  final sz = slot.size; final n = slot.nth;
  switch (slot.id) {
    case 'weather': return const MixWeatherCard();
    case 'currency': return const MixCurrencyCard();
    case 'matches': return const MixMatchesStrip();
    case 'prayer': return const MixPrayerCard();
    case 'sun': return const MixSunCard();
    case 'economy': return const MixEconomyCard();
    case 'recipe': return const MixRecipeCard();
    case 'menu': return MixMenuCard(size: sz);
    case 'quote': return MixQuoteCard(size: sz, nth: n);
    case 'verse': return MixVerseCard(size: sz);
    case 'story': return MixStoryCard(size: sz, nth: n);
    case 'country': return MixDiscoverCountryCard(size: sz, nth: n);
    case 'culture': return MixCultureCard(size: sz, nth: n);
    case 'stats': return MixCountryStatsCard(size: sz, nth: n);
    case 'authorities_world': return MixWorldAuthoritiesBand(size: sz);
    case 'jobs': return MixJobsCard(size: sz);
    case 'air': return MixAirCard(size: sz);
    case 'holidays': return MixHolidaysCard(size: sz);
    case 'quiz': return MixQuizCard(size: sz, nth: n);
    case 'joke': return MixJokeCard(size: sz, nth: n);
    case 'iss': return MixIssCard(size: sz);
    case 'crypto': return MixCryptoCard(size: sz);
    case 'tech': return MixTechCard(size: sz);
    case 'ephemeris': return const MixEphemerisCard();
    case 'nasa': return const MixNasaApodCard();
    case 'earthquake': return const MixEarthquakeCard();
    case 'media': return const MixTrendingMediaStrip();
    case 'sos': return MixSosEverywhereCard(size: sz);
    case 'money': return const MixMoneyCard();
    case 'vault': return const MixVaultCard();
  }
  return const SizedBox.shrink();
}
