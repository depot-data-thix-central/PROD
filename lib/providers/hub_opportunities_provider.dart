// lib/providers/hub_opportunities_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/hub_opportunity.dart';
import '../services/hub_opportunities_service.dart';

final hubOpportunitiesServiceProvider = Provider<HubOpportunitiesService>((ref) {
  return HubOpportunitiesService();
});

final hubOpportunitiesProvider = FutureProvider.autoDispose
    .family<List<HubOpportunity>, ({String? country, String? sector, int limit})>(
  (ref, params) async {
    final service = ref.watch(hubOpportunitiesServiceProvider);
    return await service.fetchOpportunities(
      country: params.country,
      sector: params.sector,
      limit: params.limit,
    );
  },
);

// Provider pour les opportunités par type
final hubOpportunitiesByTypeProvider = Provider.autoDispose
    .family<List<HubOpportunity>, HubOpportunityType>((ref, type) {
  final all = ref.watch(hubOpportunitiesProvider((
    country: null,
    sector: null,
    limit: 50,
  ))).valueOrNull ?? [];
  
  return all.where((o) => o.type == type).toList();
});

// Provider pour les opportunités urgentes (deadline <= 7 jours)
final hubUrgentOpportunitiesProvider = Provider.autoDispose<List<HubOpportunity>>((ref) {
  final all = ref.watch(hubOpportunitiesProvider((
    country: null,
    sector: null,
    limit: 50,
  ))).valueOrNull ?? [];
  
  return all.where((o) => o.isUrgent).toList();
});
