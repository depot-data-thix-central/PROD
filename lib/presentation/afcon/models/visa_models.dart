// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/models/visa_models.dart
// 🛂 MODÈLES VISA CAN 2027 — 195 pays · défensif · JSON ready
// ═══════════════════════════════════════════════════════════════════════════

enum VisaType {
  visaFree('Sans visa', '🟢'),
  eta('eTA (autorisation électronique)', '🟦'),
  evisa('e-Visa', '🟡'),
  visaOnArrival('Visa à l\'arrivée', '🟠'),
  embassy('Visa ambassade', '🔴'),
  unknown('À confirmer', '⚪');

  const VisaType(this.label, this.emoji);
  final String label;
  final String emoji;

  static VisaType parse(String? raw) {
    final v = (raw ?? '').toLowerCase().trim();
    if (v.contains('free') || v.contains('sans')) return VisaType.visaFree;
    if (v.contains('eta')) return VisaType.eta;
    if (v.contains('evisa') || v.contains('e-visa')) return VisaType.evisa;
    if (v.contains('arrival') || v.contains('arrivee')) return VisaType.visaOnArrival;
    if (v.contains('embassy') || v.contains('ambassade')) return VisaType.embassy;
    return VisaType.unknown;
  }
}

enum DestinationCountry {
  kenya('KE', 'Kenya', '🇰🇪', 'Nairobi', 'https://www.etakenya.go.ke'),
  tanzania('TZ', 'Tanzanie', '🇹🇿', 'Dodoma', 'https://visa.immigration.go.tz'),
  uganda('UG', 'Ouganda', '🇺🇬', 'Kampala', 'https://visas.immigration.go.ug');

  const DestinationCountry(
    this.iso2, this.label, this.flag, this.capital, this.officialUrl,
  );

  final String iso2;
  final String label;
  final String flag;
  final String capital;
  final String officialUrl; // ← AJOUT
}

class VisaResult {
  const VisaResult({
    required this.destination,
    required this.countryName,
    required this.nationality,
    required this.residence,
    required this.visaType,
    required this.eligible,
    required this.processingTime,
    required this.cost,
    required this.stayLimitDays,
    required this.requiredDocuments,
    required this.steps,
    required this.officialUrl,
    required this.warnings,
    required this.confidence,
    this.isEastAfricaVisa = false,
    this.groupVisaInfo,
  });

  final DestinationCountry destination;
  final String countryName;
  final String nationality;
  final String residence;
  final VisaType visaType;
  final bool eligible;
  final String processingTime;
  final String cost;
  final int? stayLimitDays;
  final List<String> requiredDocuments;
  final List<String> steps;
  final String officialUrl;
  final List<String> warnings;
  final double confidence;
  final bool isEastAfricaVisa;
  final String? groupVisaInfo;

  factory VisaResult.fromJson(Map<String, dynamic> j) => VisaResult(
        destination: DestinationCountry.values.firstWhere(
          (d) => d.iso2 == (j['destination'] ?? 'KE'),
          orElse: () => DestinationCountry.kenya,
        ),
        countryName: j['countryName'] ?? 'Pays',
        nationality: j['nationality'] ?? '',
        residence: j['residence'] ?? '',
        visaType: VisaType.parse(j['visaType']),
        eligible: j['eligible'] is bool ? j['eligible'] as bool : false,
        processingTime: j['processingTime'] ?? '—',
        cost: j['cost'] ?? '—',
        stayLimitDays: j['stayLimitDays'] is int ? j['stayLimitDays'] as int : null,
        requiredDocuments: (j['requiredDocuments'] as List?)?.cast<String>() ?? const [],
        steps: (j['steps'] as List?)?.cast<String>() ?? const [],
        officialUrl: j['officialUrl'] ?? '',
        warnings: (j['warnings'] as List?)?.cast<String>() ?? const [],
        confidence: (j['confidence'] as num?)?.toDouble() ?? 0.0,
        isEastAfricaVisa: j['isEastAfricaVisa'] is bool ? j['isEastAfricaVisa'] as bool : false,
        groupVisaInfo: j['groupVisaInfo'] is String ? j['groupVisaInfo'] as String : null,
      );

  Map<String, dynamic> toJson() => {
        'destination': destination.iso2,
        'countryName': countryName,
        'nationality': nationality,
        'residence': residence,
        'visaType': visaType.name,
        'eligible': eligible,
        'processingTime': processingTime,
        'cost': cost,
        'stayLimitDays': stayLimitDays,
        'requiredDocuments': requiredDocuments,
        'steps': steps,
        'officialUrl': officialUrl,
        'warnings': warnings,
        'confidence': confidence,
        'isEastAfricaVisa': isEastAfricaVisa,
        'groupVisaInfo': groupVisaInfo,
      };
}

class VisaEligibilityResponse {
  const VisaEligibilityResponse({
    required this.summary,
    required this.results,
    required this.checkedAt,
    this.eastAfricaVisaEligible = false,
  });

  final String summary;
  final List<VisaResult> results;
  final DateTime checkedAt;
  final bool eastAfricaVisaEligible;

  factory VisaEligibilityResponse.fromJson(Map<String, dynamic> j) =>
      VisaEligibilityResponse(
        summary: j['summary'] ?? '',
        results: (j['results'] as List?)
                ?.map((e) => VisaResult.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        checkedAt: DateTime.tryParse('${j['checkedAt']}') ?? DateTime.now(),
        eastAfricaVisaEligible: j['eastAfricaVisaEligible'] is bool
            ? j['eastAfricaVisaEligible'] as bool
            : false,
      );

  Map<String, dynamic> toJson() => {
        'summary': summary,
        'results': results.map((e) => e.toJson()).toList(),
        'checkedAt': checkedAt.toIso8601String(),
        'eastAfricaVisaEligible': eastAfricaVisaEligible,
      };
}

class AssistanceRequest {
  const AssistanceRequest({
    required this.id,
    required this.message,
    required this.nationality,
    required this.email,
    required this.phone,
    required this.createdAt,
    required this.status,
    this.response,
  });

  final String id;
  final String message;
  final String nationality;
  final String email;
  final String phone;
  final DateTime createdAt;
  final String status; // pending / answered / closed
  final String? response;

  factory AssistanceRequest.fromJson(Map<String, dynamic> j) =>
      AssistanceRequest(
        id: j['id'] ?? '',
        message: j['message'] ?? '',
        nationality: j['nationality'] ?? '',
        email: j['email'] ?? '',
        phone: j['phone'] ?? '',
        createdAt: DateTime.tryParse('${j['createdAt']}') ?? DateTime.now(),
        status: j['status'] ?? 'pending',
        response: j['response'] is String ? j['response'] as String : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'message': message,
        'nationality': nationality,
        'email': email,
        'phone': phone,
        'createdAt': createdAt.toIso8601String(),
        'status': status,
        'response': response,
      };
}

class CountryInfo {
  const CountryInfo({
    required this.iso2,
    required this.iso3,
    required this.nameFr,
    required this.nameEn,
    required this.flag,
    required this.region,
  });

  final String iso2;
  final String iso3;
  final String nameFr;
  final String nameEn;
  final String flag;
  final String region; // africa / europe / asia / americas / oceania

  String displayName(bool fr) => fr ? nameFr : nameEn;

  static const List<CountryInfo> all = <CountryInfo>[
    // ─── AFRIQUE (54) ───
    CountryInfo(iso2: 'DZ', iso3: 'DZA', nameFr: 'Algérie', nameEn: 'Algeria', flag: '🇩🇿', region: 'africa'),
    CountryInfo(iso2: 'AO', iso3: 'AGO', nameFr: 'Angola', nameEn: 'Angola', flag: '🇦🇴', region: 'africa'),
    CountryInfo(iso2: 'BJ', iso3: 'BEN', nameFr: 'Bénin', nameEn: 'Benin', flag: '🇧🇯', region: 'africa'),
    CountryInfo(iso2: 'BW', iso3: 'BWA', nameFr: 'Botswana', nameEn: 'Botswana', flag: '🇧🇼', region: 'africa'),
    CountryInfo(iso2: 'BF', iso3: 'BFA', nameFr: 'Burkina Faso', nameEn: 'Burkina Faso', flag: '🇧🇫', region: 'africa'),
    CountryInfo(iso2: 'BI', iso3: 'BDI', nameFr: 'Burundi', nameEn: 'Burundi', flag: '🇧🇮', region: 'africa'),
    CountryInfo(iso2: 'CV', iso3: 'CPV', nameFr: 'Cap-Vert', nameEn: 'Cabo Verde', flag: '🇨🇻', region: 'africa'),
    CountryInfo(iso2: 'CM', iso3: 'CMR', nameFr: 'Cameroun', nameEn: 'Cameroon', flag: '🇨🇲', region: 'africa'),
    CountryInfo(iso2: 'CF', iso3: 'CAF', nameFr: 'Centrafrique', nameEn: 'Central African Rep.', flag: '🇨🇫', region: 'africa'),
    CountryInfo(iso2: 'TD', iso3: 'TCD', nameFr: 'Tchad', nameEn: 'Chad', flag: '🇹🇩', region: 'africa'),
    CountryInfo(iso2: 'KM', iso3: 'COM', nameFr: 'Comores', nameEn: 'Comoros', flag: '🇰🇲', region: 'africa'),
    CountryInfo(iso2: 'CG', iso3: 'COG', nameFr: 'Congo', nameEn: 'Congo', flag: '🇨🇬', region: 'africa'),
    CountryInfo(iso2: 'CD', iso3: 'COD', nameFr: 'RD Congo', nameEn: 'DR Congo', flag: '🇨🇩', region: 'africa'),
    CountryInfo(iso2: 'CI', iso3: 'CIV', nameFr: "Côte d'Ivoire", nameEn: "Côte d'Ivoire", flag: '🇨🇮', region: 'africa'),
    CountryInfo(iso2: 'DJ', iso3: 'DJI', nameFr: 'Djibouti', nameEn: 'Djibouti', flag: '🇩🇯', region: 'africa'),
    CountryInfo(iso2: 'EG', iso3: 'EGY', nameFr: 'Égypte', nameEn: 'Egypt', flag: '🇪🇬', region: 'africa'),
    CountryInfo(iso2: 'GQ', iso3: 'GNQ', nameFr: 'Guinée équatoriale', nameEn: 'Equatorial Guinea', flag: '🇬🇶', region: 'africa'),
    CountryInfo(iso2: 'ER', iso3: 'ERI', nameFr: 'Érythrée', nameEn: 'Eritrea', flag: '🇪🇷', region: 'africa'),
    CountryInfo(iso2: 'SZ', iso3: 'SWZ', nameFr: 'Eswatini', nameEn: 'Eswatini', flag: '🇸🇿', region: 'africa'),
    CountryInfo(iso2: 'ET', iso3: 'ETH', nameFr: 'Éthiopie', nameEn: 'Ethiopia', flag: '🇪🇹', region: 'africa'),
    CountryInfo(iso2: 'GA', iso3: 'GAB', nameFr: 'Gabon', nameEn: 'Gabon', flag: '🇬🇦', region: 'africa'),
    CountryInfo(iso2: 'GM', iso3: 'GMB', nameFr: 'Gambie', nameEn: 'Gambia', flag: '🇬🇲', region: 'africa'),
    CountryInfo(iso2: 'GH', iso3: 'GHA', nameFr: 'Ghana', nameEn: 'Ghana', flag: '🇬🇭', region: 'africa'),
    CountryInfo(iso2: 'GN', iso3: 'GIN', nameFr: 'Guinée', nameEn: 'Guinea', flag: '🇬🇳', region: 'africa'),
    CountryInfo(iso2: 'GW', iso3: 'GNB', nameFr: 'Guinée-Bissau', nameEn: 'Guinea-Bissau', flag: '🇬🇼', region: 'africa'),
    CountryInfo(iso2: 'KE', iso3: 'KEN', nameFr: 'Kenya', nameEn: 'Kenya', flag: '🇰🇪', region: 'africa'),
    CountryInfo(iso2: 'LS', iso3: 'LSO', nameFr: 'Lesotho', nameEn: 'Lesotho', flag: '🇱🇸', region: 'africa'),
    CountryInfo(iso2: 'LR', iso3: 'LBR', nameFr: 'Liberia', nameEn: 'Liberia', flag: '🇱🇷', region: 'africa'),
    CountryInfo(iso2: 'LY', iso3: 'LBY', nameFr: 'Libye', nameEn: 'Libya', flag: '🇱🇾', region: 'africa'),
    CountryInfo(iso2: 'MG', iso3: 'MDG', nameFr: 'Madagascar', nameEn: 'Madagascar', flag: '🇲🇬', region: 'africa'),
    CountryInfo(iso2: 'MW', iso3: 'MWI', nameFr: 'Malawi', nameEn: 'Malawi', flag: '🇲🇼', region: 'africa'),
    CountryInfo(iso2: 'ML', iso3: 'MLI', nameFr: 'Mali', nameEn: 'Mali', flag: '🇲🇱', region: 'africa'),
    CountryInfo(iso2: 'MR', iso3: 'MRT', nameFr: 'Mauritanie', nameEn: 'Mauritania', flag: '🇲🇷', region: 'africa'),
    CountryInfo(iso2: 'MU', iso3: 'MUS', nameFr: 'Maurice', nameEn: 'Mauritius', flag: '🇲🇺', region: 'africa'),
    CountryInfo(iso2: 'MA', iso3: 'MAR', nameFr: 'Maroc', nameEn: 'Morocco', flag: '🇲🇦', region: 'africa'),
    CountryInfo(iso2: 'MZ', iso3: 'MOZ', nameFr: 'Mozambique', nameEn: 'Mozambique', flag: '🇲🇿', region: 'africa'),
    CountryInfo(iso2: 'NA', iso3: 'NAM', nameFr: 'Namibie', nameEn: 'Namibia', flag: '🇳🇦', region: 'africa'),
    CountryInfo(iso2: 'NE', iso3: 'NER', nameFr: 'Niger', nameEn: 'Niger', flag: '🇳🇪', region: 'africa'),
    CountryInfo(iso2: 'NG', iso3: 'NGA', nameFr: 'Nigeria', nameEn: 'Nigeria', flag: '🇳🇬', region: 'africa'),
    CountryInfo(iso2: 'RW', iso3: 'RWA', nameFr: 'Rwanda', nameEn: 'Rwanda', flag: '🇷🇼', region: 'africa'),
    CountryInfo(iso2: 'ST', iso3: 'STP', nameFr: 'Sao Tomé', nameEn: 'São Tomé', flag: '🇸🇹', region: 'africa'),
    CountryInfo(iso2: 'SN', iso3: 'SEN', nameFr: 'Sénégal', nameEn: 'Senegal', flag: '🇸🇳', region: 'africa'),
    CountryInfo(iso2: 'SC', iso3: 'SYC', nameFr: 'Seychelles', nameEn: 'Seychelles', flag: '🇸🇨', region: 'africa'),
    CountryInfo(iso2: 'SL', iso3: 'SLE', nameFr: 'Sierra Leone', nameEn: 'Sierra Leone', flag: '🇸🇱', region: 'africa'),
    CountryInfo(iso2: 'SO', iso3: 'SOM', nameFr: 'Somalie', nameEn: 'Somalia', flag: '🇸🇴', region: 'africa'),
    CountryInfo(iso2: 'ZA', iso3: 'ZAF', nameFr: 'Afrique du Sud', nameEn: 'South Africa', flag: '🇿🇦', region: 'africa'),
    CountryInfo(iso2: 'SS', iso3: 'SSD', nameFr: 'Soudan du Sud', nameEn: 'South Sudan', flag: '🇸🇸', region: 'africa'),
    CountryInfo(iso2: 'SD', iso3: 'SDN', nameFr: 'Soudan', nameEn: 'Sudan', flag: '🇸🇩', region: 'africa'),
    CountryInfo(iso2: 'TZ', iso3: 'TZA', nameFr: 'Tanzanie', nameEn: 'Tanzania', flag: '🇹🇿', region: 'africa'),
    CountryInfo(iso2: 'TG', iso3: 'TGO', nameFr: 'Togo', nameEn: 'Togo', flag: '🇹🇬', region: 'africa'),
    CountryInfo(iso2: 'TN', iso3: 'TUN', nameFr: 'Tunisie', nameEn: 'Tunisia', flag: '🇹🇳', region: 'africa'),
    CountryInfo(iso2: 'UG', iso3: 'UGA', nameFr: 'Ouganda', nameEn: 'Uganda', flag: '🇺🇬', region: 'africa'),
    CountryInfo(iso2: 'ZM', iso3: 'ZMB', nameFr: 'Zambie', nameEn: 'Zambia', flag: '🇿🇲', region: 'africa'),
    CountryInfo(iso2: 'ZW', iso3: 'ZWE', nameFr: 'Zimbabwe', nameEn: 'Zimbabwe', flag: '🇿🇼', region: 'africa'),
    // ─── EUROPE (44) ───
    CountryInfo(iso2: 'AL', iso3: 'ALB', nameFr: 'Albanie', nameEn: 'Albania', flag: '🇦🇱', region: 'europe'),
    CountryInfo(iso2: 'AD', iso3: 'AND', nameFr: 'Andorre', nameEn: 'Andorra', flag: '🇦🇩', region: 'europe'),
    CountryInfo(iso2: 'AT', iso3: 'AUT', nameFr: 'Autriche', nameEn: 'Austria', flag: '🇦🇹', region: 'europe'),
    CountryInfo(iso2: 'BY', iso3: 'BLR', nameFr: 'Biélorussie', nameEn: 'Belarus', flag: '🇧🇾', region: 'europe'),
    CountryInfo(iso2: 'BE', iso3: 'BEL', nameFr: 'Belgique', nameEn: 'Belgium', flag: '🇧🇪', region: 'europe'),
    CountryInfo(iso2: 'BA', iso3: 'BIH', nameFr: 'Bosnie-Herzégovine', nameEn: 'Bosnia', flag: '🇧🇦', region: 'europe'),
    CountryInfo(iso2: 'BG', iso3: 'BGR', nameFr: 'Bulgarie', nameEn: 'Bulgaria', flag: '🇧🇬', region: 'europe'),
    CountryInfo(iso2: 'HR', iso3: 'HRV', nameFr: 'Croatie', nameEn: 'Croatia', flag: '🇭🇷', region: 'europe'),
    CountryInfo(iso2: 'CY', iso3: 'CYP', nameFr: 'Chypre', nameEn: 'Cyprus', flag: '🇨🇾', region: 'europe'),
    CountryInfo(iso2: 'CZ', iso3: 'CZE', nameFr: 'Tchéquie', nameEn: 'Czechia', flag: '🇨🇿', region: 'europe'),
    CountryInfo(iso2: 'DK', iso3: 'DNK', nameFr: 'Danemark', nameEn: 'Denmark', flag: '🇩🇰', region: 'europe'),
    CountryInfo(iso2: 'EE', iso3: 'EST', nameFr: 'Estonie', nameEn: 'Estonia', flag: '🇪🇪', region: 'europe'),
    CountryInfo(iso2: 'FI', iso3: 'FIN', nameFr: 'Finlande', nameEn: 'Finland', flag: '🇫🇮', region: 'europe'),
    CountryInfo(iso2: 'FR', iso3: 'FRA', nameFr: 'France', nameEn: 'France', flag: '🇫🇷', region: 'europe'),
    CountryInfo(iso2: 'DE', iso3: 'DEU', nameFr: 'Allemagne', nameEn: 'Germany', flag: '🇩🇪', region: 'europe'),
    CountryInfo(iso2: 'GR', iso3: 'GRC', nameFr: 'Grèce', nameEn: 'Greece', flag: '🇬🇷', region: 'europe'),
    CountryInfo(iso2: 'HU', iso3: 'HUN', nameFr: 'Hongrie', nameEn: 'Hungary', flag: '🇭🇺', region: 'europe'),
    CountryInfo(iso2: 'IS', iso3: 'ISL', nameFr: 'Islande', nameEn: 'Iceland', flag: '🇮🇸', region: 'europe'),
    CountryInfo(iso2: 'IE', iso3: 'IRL', nameFr: 'Irlande', nameEn: 'Ireland', flag: '🇮🇪', region: 'europe'),
    CountryInfo(iso2: 'IT', iso3: 'ITA', nameFr: 'Italie', nameEn: 'Italy', flag: '🇮🇹', region: 'europe'),
    CountryInfo(iso2: 'XK', iso3: 'XKX', nameFr: 'Kosovo', nameEn: 'Kosovo', flag: '🇽🇰', region: 'europe'),
    CountryInfo(iso2: 'LV', iso3: 'LVA', nameFr: 'Lettonie', nameEn: 'Latvia', flag: '🇱🇻', region: 'europe'),
    CountryInfo(iso2: 'LI', iso3: 'LIE', nameFr: 'Liechtenstein', nameEn: 'Liechtenstein', flag: '🇱🇮', region: 'europe'),
    CountryInfo(iso2: 'LT', iso3: 'LTU', nameFr: 'Lituanie', nameEn: 'Lithuania', flag: '🇱🇹', region: 'europe'),
    CountryInfo(iso2: 'LU', iso3: 'LUX', nameFr: 'Luxembourg', nameEn: 'Luxembourg', flag: '🇱🇺', region: 'europe'),
    CountryInfo(iso2: 'MT', iso3: 'MLT', nameFr: 'Malte', nameEn: 'Malta', flag: '🇲🇹', region: 'europe'),
    CountryInfo(iso2: 'MD', iso3: 'MDA', nameFr: 'Moldavie', nameEn: 'Moldova', flag: '🇲🇩', region: 'europe'),
    CountryInfo(iso2: 'MC', iso3: 'MCO', nameFr: 'Monaco', nameEn: 'Monaco', flag: '🇲🇨', region: 'europe'),
    CountryInfo(iso2: 'ME', iso3: 'MNE', nameFr: 'Monténégro', nameEn: 'Montenegro', flag: '🇲🇪', region: 'europe'),
    CountryInfo(iso2: 'NL', iso3: 'NLD', nameFr: 'Pays-Bas', nameEn: 'Netherlands', flag: '🇳🇱', region: 'europe'),
    CountryInfo(iso2: 'MK', iso3: 'MKD', nameFr: 'Macédoine du Nord', nameEn: 'North Macedonia', flag: '🇲🇰', region: 'europe'),
    CountryInfo(iso2: 'NO', iso3: 'NOR', nameFr: 'Norvège', nameEn: 'Norway', flag: '🇳🇴', region: 'europe'),
    CountryInfo(iso2: 'PL', iso3: 'POL', nameFr: 'Pologne', nameEn: 'Poland', flag: '🇵🇱', region: 'europe'),
    CountryInfo(iso2: 'PT', iso3: 'PRT', nameFr: 'Portugal', nameEn: 'Portugal', flag: '🇵🇹', region: 'europe'),
    CountryInfo(iso2: 'RO', iso3: 'ROU', nameFr: 'Roumanie', nameEn: 'Romania', flag: '🇷🇴', region: 'europe'),
    CountryInfo(iso2: 'RU', iso3: 'RUS', nameFr: 'Russie', nameEn: 'Russia', flag: '🇷🇺', region: 'europe'),
    CountryInfo(iso2: 'SM', iso3: 'SMR', nameFr: 'Saint-Marin', nameEn: 'San Marino', flag: '🇸🇲', region: 'europe'),
    CountryInfo(iso2: 'RS', iso3: 'SRB', nameFr: 'Serbie', nameEn: 'Serbia', flag: '🇷🇸', region: 'europe'),
    CountryInfo(iso2: 'SK', iso3: 'SVK', nameFr: 'Slovaquie', nameEn: 'Slovakia', flag: '🇸🇰', region: 'europe'),
    CountryInfo(iso2: 'SI', iso3: 'SVN', nameFr: 'Slovénie', nameEn: 'Slovenia', flag: '🇸🇮', region: 'europe'),
    CountryInfo(iso2: 'ES', iso3: 'ESP', nameFr: 'Espagne', nameEn: 'Spain', flag: '🇪🇸', region: 'europe'),
    CountryInfo(iso2: 'SE', iso3: 'SWE', nameFr: 'Suède', nameEn: 'Sweden', flag: '🇸🇪', region: 'europe'),
    CountryInfo(iso2: 'CH', iso3: 'CHE', nameFr: 'Suisse', nameEn: 'Switzerland', flag: '🇨🇭', region: 'europe'),
    CountryInfo(iso2: 'UA', iso3: 'UKR', nameFr: 'Ukraine', nameEn: 'Ukraine', flag: '🇺🇦', region: 'europe'),
    CountryInfo(iso2: 'GB', iso3: 'GBR', nameFr: 'Royaume-Uni', nameEn: 'United Kingdom', flag: '🇬🇧', region: 'europe'),
    CountryInfo(iso2: 'VA', iso3: 'VAT', nameFr: 'Vatican', nameEn: 'Vatican', flag: '🇻🇦', region: 'europe'),
    // ─── ASIE (48) ───
    CountryInfo(iso2: 'AF', iso3: 'AFG', nameFr: 'Afghanistan', nameEn: 'Afghanistan', flag: '🇦🇫', region: 'asia'),
    CountryInfo(iso2: 'AM', iso3: 'ARM', nameFr: 'Arménie', nameEn: 'Armenia', flag: '🇦🇲', region: 'asia'),
    CountryInfo(iso2: 'AZ', iso3: 'AZE', nameFr: 'Azerbaïdjan', nameEn: 'Azerbaijan', flag: '🇦🇿', region: 'asia'),
    CountryInfo(iso2: 'BH', iso3: 'BHR', nameFr: 'Bahreïn', nameEn: 'Bahrain', flag: '🇧🇭', region: 'asia'),
    CountryInfo(iso2: 'BD', iso3: 'BGD', nameFr: 'Bangladesh', nameEn: 'Bangladesh', flag: '🇧🇩', region: 'asia'),
    CountryInfo(iso2: 'BT', iso3: 'BTN', nameFr: 'Bhoutan', nameEn: 'Bhutan', flag: '🇧🇹', region: 'asia'),
    CountryInfo(iso2: 'BN', iso3: 'BRN', nameFr: 'Brunei', nameEn: 'Brunei', flag: '🇧🇳', region: 'asia'),
    CountryInfo(iso2: 'KH', iso3: 'KHM', nameFr: 'Cambodge', nameEn: 'Cambodia', flag: '🇰🇭', region: 'asia'),
    CountryInfo(iso2: 'CN', iso3: 'CHN', nameFr: 'Chine', nameEn: 'China', flag: '🇨🇳', region: 'asia'),
    CountryInfo(iso2: 'GE', iso3: 'GEO', nameFr: 'Géorgie', nameEn: 'Georgia', flag: '🇬🇪', region: 'asia'),
    CountryInfo(iso2: 'IN', iso3: 'IND', nameFr: 'Inde', nameEn: 'India', flag: '🇮🇳', region: 'asia'),
    CountryInfo(iso2: 'ID', iso3: 'IDN', nameFr: 'Indonésie', nameEn: 'Indonesia', flag: '🇮🇩', region: 'asia'),
    CountryInfo(iso2: 'IR', iso3: 'IRN', nameFr: 'Iran', nameEn: 'Iran', flag: '🇮🇷', region: 'asia'),
    CountryInfo(iso2: 'IQ', iso3: 'IRQ', nameFr: 'Irak', nameEn: 'Iraq', flag: '🇮🇶', region: 'asia'),
    CountryInfo(iso2: 'IL', iso3: 'ISR', nameFr: 'Israël', nameEn: 'Israel', flag: '🇮🇱', region: 'asia'),
    CountryInfo(iso2: 'JP', iso3: 'JPN', nameFr: 'Japon', nameEn: 'Japan', flag: '🇯🇵', region: 'asia'),
    CountryInfo(iso2: 'JO', iso3: 'JOR', nameFr: 'Jordanie', nameEn: 'Jordan', flag: '🇯🇴', region: 'asia'),
    CountryInfo(iso2: 'KZ', iso3: 'KAZ', nameFr: 'Kazakhstan', nameEn: 'Kazakhstan', flag: '🇰🇿', region: 'asia'),
    CountryInfo(iso2: 'KW', iso3: 'KWT', nameFr: 'Koweït', nameEn: 'Kuwait', flag: '🇰🇼', region: 'asia'),
    CountryInfo(iso2: 'KG', iso3: 'KGZ', nameFr: 'Kirghizistan', nameEn: 'Kyrgyzstan', flag: '🇰🇬', region: 'asia'),
    CountryInfo(iso2: 'LA', iso3: 'LAO', nameFr: 'Laos', nameEn: 'Laos', flag: '🇱🇦', region: 'asia'),
    CountryInfo(iso2: 'LB', iso3: 'LBN', nameFr: 'Liban', nameEn: 'Lebanon', flag: '🇱🇧', region: 'asia'),
    CountryInfo(iso2: 'MY', iso3: 'MYS', nameFr: 'Malaisie', nameEn: 'Malaysia', flag: '🇲🇾', region: 'asia'),
    CountryInfo(iso2: 'MV', iso3: 'MDV', nameFr: 'Maldives', nameEn: 'Maldives', flag: '🇲🇻', region: 'asia'),
    CountryInfo(iso2: 'MN', iso3: 'MNG', nameFr: 'Mongolie', nameEn: 'Mongolia', flag: '🇲🇳', region: 'asia'),
    CountryInfo(iso2: 'MM', iso3: 'MMR', nameFr: 'Myanmar', nameEn: 'Myanmar', flag: '🇲🇲', region: 'asia'),
    CountryInfo(iso2: 'NP', iso3: 'NPL', nameFr: 'Népal', nameEn: 'Nepal', flag: '🇳🇵', region: 'asia'),
    CountryInfo(iso2: 'KP', iso3: 'PRK', nameFr: 'Corée du Nord', nameEn: 'North Korea', flag: '🇰🇵', region: 'asia'),
    CountryInfo(iso2: 'OM', iso3: 'OMN', nameFr: 'Oman', nameEn: 'Oman', flag: '🇴🇲', region: 'asia'),
    CountryInfo(iso2: 'PK', iso3: 'PAK', nameFr: 'Pakistan', nameEn: 'Pakistan', flag: '🇵🇰', region: 'asia'),
    CountryInfo(iso2: 'PS', iso3: 'PSE', nameFr: 'Palestine', nameEn: 'Palestine', flag: '🇵🇸', region: 'asia'),
    CountryInfo(iso2: 'PH', iso3: 'PHL', nameFr: 'Philippines', nameEn: 'Philippines', flag: '🇵🇭', region: 'asia'),
    CountryInfo(iso2: 'QA', iso3: 'QAT', nameFr: 'Qatar', nameEn: 'Qatar', flag: '🇶🇦', region: 'asia'),
    CountryInfo(iso2: 'SA', iso3: 'SAU', nameFr: 'Arabie saoudite', nameEn: 'Saudi Arabia', flag: '🇸🇦', region: 'asia'),
    CountryInfo(iso2: 'SG', iso3: 'SGP', nameFr: 'Singapour', nameEn: 'Singapore', flag: '🇸🇬', region: 'asia'),
    CountryInfo(iso2: 'KR', iso3: 'KOR', nameFr: 'Corée du Sud', nameEn: 'South Korea', flag: '🇰🇷', region: 'asia'),
    CountryInfo(iso2: 'LK', iso3: 'LKA', nameFr: 'Sri Lanka', nameEn: 'Sri Lanka', flag: '🇱🇰', region: 'asia'),
    CountryInfo(iso2: 'SY', iso3: 'SYR', nameFr: 'Syrie', nameEn: 'Syria', flag: '🇸🇾', region: 'asia'),
    CountryInfo(iso2: 'TW', iso3: 'TWN', nameFr: 'Taïwan', nameEn: 'Taiwan', flag: '🇹🇼', region: 'asia'),
    CountryInfo(iso2: 'TJ', iso3: 'TJK', nameFr: 'Tadjikistan', nameEn: 'Tajikistan', flag: '🇹🇯', region: 'asia'),
    CountryInfo(iso2: 'TH', iso3: 'THA', nameFr: 'Thaïlande', nameEn: 'Thailand', flag: '🇹🇭', region: 'asia'),
    CountryInfo(iso2: 'TL', iso3: 'TLS', nameFr: 'Timor oriental', nameEn: 'Timor-Leste', flag: '🇹🇱', region: 'asia'),
    CountryInfo(iso2: 'TR', iso3: 'TUR', nameFr: 'Turquie', nameEn: 'Turkey', flag: '🇹🇷', region: 'asia'),
    CountryInfo(iso2: 'TM', iso3: 'TKM', nameFr: 'Turkménistan', nameEn: 'Turkmenistan', flag: '🇹🇲', region: 'asia'),
    CountryInfo(iso2: 'AE', iso3: 'ARE', nameFr: 'Émirats arabes unis', nameEn: 'UAE', flag: '🇦🇪', region: 'asia'),
    CountryInfo(iso2: 'UZ', iso3: 'UZB', nameFr: 'Ouzbékistan', nameEn: 'Uzbekistan', flag: '🇺🇿', region: 'asia'),
    CountryInfo(iso2: 'VN', iso3: 'VNM', nameFr: 'Viêt Nam', nameEn: 'Vietnam', flag: '🇻🇳', region: 'asia'),
    CountryInfo(iso2: 'YE', iso3: 'YEM', nameFr: 'Yémen', nameEn: 'Yemen', flag: '🇾🇪', region: 'asia'),
    // ─── AMÉRIQUES (35) ───
    CountryInfo(iso2: 'AG', iso3: 'ATG', nameFr: 'Antigua-et-Barbuda', nameEn: 'Antigua and Barbuda', flag: '🇦🇬', region: 'americas'),
    CountryInfo(iso2: 'AR', iso3: 'ARG', nameFr: 'Argentine', nameEn: 'Argentina', flag: '🇦🇷', region: 'americas'),
    CountryInfo(iso2: 'BS', iso3: 'BHS', nameFr: 'Bahamas', nameEn: 'Bahamas', flag: '🇧🇸', region: 'americas'),
    CountryInfo(iso2: 'BB', iso3: 'BRB', nameFr: 'Barbade', nameEn: 'Barbados', flag: '🇧🇧', region: 'americas'),
    CountryInfo(iso2: 'BZ', iso3: 'BLZ', nameFr: 'Belize', nameEn: 'Belize', flag: '🇧🇿', region: 'americas'),
    CountryInfo(iso2: 'BO', iso3: 'BOL', nameFr: 'Bolivie', nameEn: 'Bolivia', flag: '🇧🇴', region: 'americas'),
    CountryInfo(iso2: 'BR', iso3: 'BRA', nameFr: 'Brésil', nameEn: 'Brazil', flag: '🇧🇷', region: 'americas'),
    CountryInfo(iso2: 'CA', iso3: 'CAN', nameFr: 'Canada', nameEn: 'Canada', flag: '🇨🇦', region: 'americas'),
    CountryInfo(iso2: 'CL', iso3: 'CHL', nameFr: 'Chili', nameEn: 'Chile', flag: '🇨🇱', region: 'americas'),
    CountryInfo(iso2: 'CO', iso3: 'COL', nameFr: 'Colombie', nameEn: 'Colombia', flag: '🇨🇴', region: 'americas'),
    CountryInfo(iso2: 'CR', iso3: 'CRI', nameFr: 'Costa Rica', nameEn: 'Costa Rica', flag: '🇨🇷', region: 'americas'),
    CountryInfo(iso2: 'CU', iso3: 'CUB', nameFr: 'Cuba', nameEn: 'Cuba', flag: '🇨🇺', region: 'americas'),
    CountryInfo(iso2: 'DM', iso3: 'DMA', nameFr: 'Dominique', nameEn: 'Dominica', flag: '🇩🇲', region: 'americas'),
    CountryInfo(iso2: 'DO', iso3: 'DOM', nameFr: 'République dominicaine', nameEn: 'Dominican Rep.', flag: '🇩🇴', region: 'americas'),
    CountryInfo(iso2: 'EC', iso3: 'ECU', nameFr: 'Équateur', nameEn: 'Ecuador', flag: '🇪🇨', region: 'americas'),
    CountryInfo(iso2: 'SV', iso3: 'SLV', nameFr: 'Salvador', nameEn: 'El Salvador', flag: '🇸🇻', region: 'americas'),
    CountryInfo(iso2: 'GD', iso3: 'GRD', nameFr: 'Grenade', nameEn: 'Grenada', flag: '🇬🇩', region: 'americas'),
    CountryInfo(iso2: 'GT', iso3: 'GTM', nameFr: 'Guatemala', nameEn: 'Guatemala', flag: '🇬🇹', region: 'americas'),
    CountryInfo(iso2: 'GY', iso3: 'GUY', nameFr: 'Guyana', nameEn: 'Guyana', flag: '🇬🇾', region: 'americas'),
    CountryInfo(iso2: 'HT', iso3: 'HTI', nameFr: 'Haïti', nameEn: 'Haiti', flag: '🇭🇹', region: 'americas'),
    CountryInfo(iso2: 'HN', iso3: 'HND', nameFr: 'Honduras', nameEn: 'Honduras', flag: '🇭🇳', region: 'americas'),
    CountryInfo(iso2: 'JM', iso3: 'JAM', nameFr: 'Jamaïque', nameEn: 'Jamaica', flag: '🇯🇲', region: 'americas'),
    CountryInfo(iso2: 'MX', iso3: 'MEX', nameFr: 'Mexique', nameEn: 'Mexico', flag: '🇲🇽', region: 'americas'),
    CountryInfo(iso2: 'NI', iso3: 'NIC', nameFr: 'Nicaragua', nameEn: 'Nicaragua', flag: '🇳🇮', region: 'americas'),
    CountryInfo(iso2: 'PA', iso3: 'PAN', nameFr: 'Panama', nameEn: 'Panama', flag: '🇵🇦', region: 'americas'),
    CountryInfo(iso2: 'PY', iso3: 'PRY', nameFr: 'Paraguay', nameEn: 'Paraguay', flag: '🇵🇾', region: 'americas'),
    CountryInfo(iso2: 'PE', iso3: 'PER', nameFr: 'Pérou', nameEn: 'Peru', flag: '🇵🇪', region: 'americas'),
    CountryInfo(iso2: 'KN', iso3: 'KNA', nameFr: 'Saint-Kitts-et-Nevis', nameEn: 'St Kitts and Nevis', flag: '🇰🇳', region: 'americas'),
    CountryInfo(iso2: 'LC', iso3: 'LCA', nameFr: 'Sainte-Lucie', nameEn: 'St Lucia', flag: '🇱🇨', region: 'americas'),
    CountryInfo(iso2: 'VC', iso3: 'VCT', nameFr: 'Saint-Vincent', nameEn: 'St Vincent', flag: '🇻🇨', region: 'americas'),
    CountryInfo(iso2: 'SR', iso3: 'SUR', nameFr: 'Suriname', nameEn: 'Suriname', flag: '🇸🇷', region: 'americas'),
    CountryInfo(iso2: 'TT', iso3: 'TTO', nameFr: 'Trinité-et-Tobago', nameEn: 'Trinidad and Tobago', flag: '🇹🇹', region: 'americas'),
    CountryInfo(iso2: 'US', iso3: 'USA', nameFr: 'États-Unis', nameEn: 'United States', flag: '🇺🇸', region: 'americas'),
    CountryInfo(iso2: 'UY', iso3: 'URY', nameFr: 'Uruguay', nameEn: 'Uruguay', flag: '🇺🇾', region: 'americas'),
    CountryInfo(iso2: 'VE', iso3: 'VEN', nameFr: 'Venezuela', nameEn: 'Venezuela', flag: '🇻🇪', region: 'americas'),
    // ─── OCÉANIE (14) ───
    CountryInfo(iso2: 'AU', iso3: 'AUS', nameFr: 'Australie', nameEn: 'Australia', flag: '🇦🇺', region: 'oceania'),
    CountryInfo(iso2: 'FJ', iso3: 'FJI', nameFr: 'Fidji', nameEn: 'Fiji', flag: '🇫🇯', region: 'oceania'),
    CountryInfo(iso2: 'KI', iso3: 'KIR', nameFr: 'Kiribati', nameEn: 'Kiribati', flag: '🇰🇮', region: 'oceania'),
    CountryInfo(iso2: 'MH', iso3: 'MHL', nameFr: 'Îles Marshall', nameEn: 'Marshall Islands', flag: '🇲🇭', region: 'oceania'),
    CountryInfo(iso2: 'FM', iso3: 'FSM', nameFr: 'Micronésie', nameEn: 'Micronesia', flag: '🇫🇲', region: 'oceania'),
    CountryInfo(iso2: 'NR', iso3: 'NRU', nameFr: 'Nauru', nameEn: 'Nauru', flag: '🇳🇷', region: 'oceania'),
    CountryInfo(iso2: 'NZ', iso3: 'NZL', nameFr: 'Nouvelle-Zélande', nameEn: 'New Zealand', flag: '🇳🇿', region: 'oceania'),
    CountryInfo(iso2: 'PW', iso3: 'PLW', nameFr: 'Palaos', nameEn: 'Palau', flag: '🇵🇼', region: 'oceania'),
    CountryInfo(iso2: 'PG', iso3: 'PNG', nameFr: 'Papouasie-N.-Guinée', nameEn: 'Papua New Guinea', flag: '🇵🇬', region: 'oceania'),
    CountryInfo(iso2: 'WS', iso3: 'WSM', nameFr: 'Samoa', nameEn: 'Samoa', flag: '🇼🇸', region: 'oceania'),
    CountryInfo(iso2: 'SB', iso3: 'SLB', nameFr: 'Îles Salomon', nameEn: 'Solomon Islands', flag: '🇸🇧', region: 'oceania'),
    CountryInfo(iso2: 'TO', iso3: 'TON', nameFr: 'Tonga', nameEn: 'Tonga', flag: '🇹🇴', region: 'oceania'),
    CountryInfo(iso2: 'TV', iso3: 'TUV', nameFr: 'Tuvalu', nameEn: 'Tuvalu', flag: '🇹🇻', region: 'oceania'),
    CountryInfo(iso2: 'VU', iso3: 'VUT', nameFr: 'Vanuatu', nameEn: 'Vanuatu', flag: '🇻🇺', region: 'oceania'),
  ];

  static CountryInfo? byIso2(String iso2) =>
      all.where((c) => c.iso2 == iso2.toUpperCase()).firstOrNull;

  static List<CountryInfo> search(String query, {bool fr = true}) {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return all;
    return all
        .where((c) =>
            c.nameFr.toLowerCase().contains(q) ||
            c.nameEn.toLowerCase().contains(q) ||
            c.iso2.toLowerCase() == q ||
            c.iso3.toLowerCase() == q)
        .toList()
      ..sort((a, b) => a.nameFr.compareTo(b.nameFr));
  }

  /// Pays avec visa sans formalités pour CAN 2027 (EAC + COMESA privilégiés).
  static const Set<String> eastAfricaCommunity = {'KE', 'TZ', 'UG', 'RW', 'BI', 'SS', 'CD', 'SO'};
}
