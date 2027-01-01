// lib/models/hub_opportunity.dart
import 'package:flutter/material.dart';

enum HubOpportunityType {
  tender,      // Appel d'offres
  grant,       // Subvention
  job,         // Offre d'emploi
  event,       // Événement professionnel
  b2b,         // Opportunité B2B
  funding,     // Financement
}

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
        return const Color(0xFFD4AF37); // Or
      case HubOpportunityType.grant:
        return const Color(0xFF16A34A); // Vert
      case HubOpportunityType.job:
        return const Color(0xFF2563EB); // Bleu
      case HubOpportunityType.event:
        return const Color(0xFF9333EA); // Violet
      case HubOpportunityType.b2b:
        return const Color(0xFF0891B2); // Cyan
      case HubOpportunityType.funding:
        return const Color(0xFFDC2626); // Rouge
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

  factory HubOpportunity.fromJson(Map<String, dynamic> json) {
    return HubOpportunity(
      id: json['id'] as String,
      type: HubOpportunityType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => HubOpportunityType.b2b,
      ),
      source: HubOpportunitySource.values.firstWhere(
        (e) => e.name == json['source'],
        orElse: () => HubOpportunitySource.tendersApi,
      ),
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      organization: json['organization'] as String,
      logoUrl: json['logo_url'] as String?,
      imageUrl: json['image_url'] as String?,
      country: json['country'] as String,
      city: json['city'] as String?,
      sector: json['sector'] as String?,
      amount: (json['amount'] as num?)?.toDouble(),
      currency: json['currency'] as String?,
      deadline: json['deadline'] != null
          ? DateTime.tryParse(json['deadline'] as String)
          : null,
      publishedAt: DateTime.parse(json['published_at'] as String),
      url: json['url'] as String,
      metadata: json['metadata'] as Map<String, dynamic>? ?? {},
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.name,
      'source': source.name,
      'title': title,
      'description': description,
      'organization': organization,
      'logo_url': logoUrl,
      'image_url': imageUrl,
      'country': country,
      'city': city,
      'sector': sector,
      'amount': amount,
      'currency': currency,
      'deadline': deadline?.toIso8601String(),
      'published_at': publishedAt.toIso8601String(),
      'url': url,
      'metadata': metadata,
    };
  }
}
