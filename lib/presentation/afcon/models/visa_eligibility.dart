class VisaEligibilityResponse {
  final String summary;
  final List<VisaResult> results;

  VisaEligibilityResponse({required this.summary, required this.results});

  factory VisaEligibilityResponse.fromJson(Map<String, dynamic> j) =>
      VisaEligibilityResponse(
        summary: j['summary'] ?? '',
        results: (j['results'] as List)
            .map((e) => VisaResult.fromJson(e))
            .toList(),
      );
}

class VisaResult {
  final String country;
  final String countryName;
  final bool? eligible;
  final String visaType;
  final String processingTime;
  final String cost;
  final int? stayLimitDays;
  final List<String> requiredDocuments;
  final List<String> steps;
  final String officialUrl;
  final List<String> warnings;
  final double confidence;

  VisaResult({
    required this.country,
    required this.countryName,
    required this.eligible,
    required this.visaType,
    required this.processingTime,
    required this.cost,
    required this.stayLimitDays,
    required this.requiredDocuments,
    required this.steps,
    required this.officialUrl,
    required this.warnings,
    required this.confidence,
  });

  factory VisaResult.fromJson(Map<String, dynamic> j) => VisaResult(
        country: j['country'] ?? '',
        countryName: j['countryName'] ?? '',
        eligible: j['eligible'] as bool?,
        visaType: j['visaType'] ?? 'unknown',
        processingTime: j['processingTime'] ?? '—',
        cost: j['cost'] ?? '—',
        stayLimitDays: j['stayLimitDays'] as int?,
        requiredDocuments:
            (j['requiredDocuments'] as List?)?.cast<String>() ?? const [],
        steps: (j['steps'] as List?)?.cast<String>() ?? const [],
        officialUrl: j['officialUrl'] ?? '',
        warnings: (j['warnings'] as List?)?.cast<String>() ?? const [],
        confidence: (j['confidence'] as num?)?.toDouble() ?? 0.0,
      );
}
