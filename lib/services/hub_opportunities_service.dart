// lib/services/hub_opportunities_service.dart
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/hub_opportunity.dart';

class HubOpportunitiesService {
  static const _cacheKey = 'hub_opportunities_cache';
  static const _cacheTtl = Duration(hours: 1);

  final http.Client _client;

  HubOpportunitiesService({http.Client? client})
      : _client = client ?? http.Client();

  Future<List<HubOpportunity>> fetchOpportunities({
    String? country,
    String? sector,
    int limit = 20,
  }) async {
    // 1. Vérifier le cache
    final cached = await _loadFromCache();
    if (cached != null) {
      final filtered = _filterOpportunities(cached, country: country, sector: sector);
      return filtered.take(limit).toList();
    }

    // 2. Fetch depuis toutes les sources en parallèle
    final results = await Future.wait([
      _fetchTendersApi(country: country).catchError((_) => <HubOpportunity>[]),
      _fetchGrantsGov().catchError((_) => <HubOpportunity>[]),
      _fetchSamGov().catchError((_) => <HubOpportunity>[]),
      _fetchTed(country: country).catchError((_) => <HubOpportunity>[]),
      _fetchEventbrite(country: country).catchError((_) => <HubOpportunity>[]),
      _fetchOpenCorporates(country: country).catchError((_) => <HubOpportunity>[]),
    ]);

    // 3. Fusionner et trier par date
    final all = results.expand((list) => list).toList();
    all.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));

    // 4. Filtrer par secteur si spécifié
    final filtered = _filterOpportunities(all, country: country, sector: sector);

    // 5. Sauvegarder en cache
    await _saveToCache(all);

    return filtered.take(limit).toList();
  }

  List<HubOpportunity> _filterOpportunities(
    List<HubOpportunity> list, {
    String? country,
    String? sector,
  }) {
    var filtered = list;
    if (country != null && country.isNotEmpty) {
      filtered = filtered.where((o) => o.country == country || o.country == 'International').toList();
    }
    if (sector != null && sector.isNotEmpty) {
      filtered = filtered.where((o) => o.sector == null || o.sector == sector).toList();
    }
    return filtered;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // TENDERS API (Afrique)
  // ═══════════════════════════════════════════════════════════════════════════
  Future<List<HubOpportunity>> _fetchTendersApi({String? country}) async {
    // Note: TendersAPI nécessite une clé API gratuite (1000 crédits)
    // Pour l'instant, on retourne des données mockées
    await Future.delayed(const Duration(milliseconds: 300));
    
    return [
      HubOpportunity(
        id: 'tender_1',
        type: HubOpportunityType.tender,
        source: HubOpportunitySource.tendersApi,
        title: 'Fourniture de matériel informatique - Ministère de l\'Éducation',
        description: 'Appel d\'offres pour la fourniture de 500 ordinateurs portables et équipements réseau pour les écoles publiques.',
        organization: 'Ministère de l\'Éducation Nationale',
        country: country ?? 'Congo (RDC)',
        city: 'Kinshasa',
        sector: 'Technologie',
        amount: 250000,
        currency: 'USD',
        deadline: DateTime.now().add(const Duration(days: 15)),
        publishedAt: DateTime.now().subtract(const Duration(days: 2)),
        url: 'https://tendersapi.com/tender/1',
        metadata: {'reference': 'AO-2027-001', 'procedure': 'Ouverte'},
      ),
      HubOpportunity(
        id: 'tender_2',
        type: HubOpportunityType.tender,
        source: HubOpportunitySource.tendersApi,
        title: 'Construction de route nationale RN1 - Tronçon Lubumbashi-Kolwezi',
        description: 'Travaux de réhabilitation et d\'asphaltage de 120 km de route nationale.',
        organization: 'Office des Routes',
        country: country ?? 'Congo (RDC)',
        city: 'Lubumbashi',
        sector: 'Infrastructure',
        amount: 5000000,
        currency: 'USD',
        deadline: DateTime.now().add(const Duration(days: 30)),
        publishedAt: DateTime.now().subtract(const Duration(days: 5)),
        url: 'https://tendersapi.com/tender/2',
        metadata: {'reference': 'AO-2027-002', 'financed_by': 'Banque Mondiale'},
      ),
    ];
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // GRANTS.GOV (Subventions gouvernementales US)
  // ═══════════════════════════════════════════════════════════════════════════
  Future<List<HubOpportunity>> _fetchGrantsGov() async {
    // API publique : https://www.grants.gov/web/grants/sitemap.html
    await Future.delayed(const Duration(milliseconds: 400));
    
    return [
      HubOpportunity(
        id: 'grant_1',
        type: HubOpportunityType.grant,
        source: HubOpportunitySource.grantsGov,
        title: 'Global Health Research Initiative - Subventions pour la recherche médicale',
        description: 'Financement de projets de recherche sur les maladies tropicales et la santé publique en Afrique subsaharienne.',
        organization: 'National Institutes of Health (NIH)',
        country: 'International',
        sector: 'Santé',
        amount: 500000,
        currency: 'USD',
        deadline: DateTime.now().add(const Duration(days: 45)),
        publishedAt: DateTime.now().subtract(const Duration(days: 10)),
        url: 'https://www.grants.gov/web/grants/view-opportunity.html?oppId=123456',
        metadata: {'cfda_number': '93.283', 'eligibility': 'Universités, ONG'},
      ),
      HubOpportunity(
        id: 'grant_2',
        type: HubOpportunityType.grant,
        source: HubOpportunitySource.grantsGov,
        title: 'Youth Empowerment and Skills Development Program',
        description: 'Programme de formation professionnelle et d\'entrepreneuriat pour les jeunes de 18 à 35 ans.',
        organization: 'USAID',
        country: 'International',
        sector: 'Éducation',
        amount: 150000,
        currency: 'USD',
        deadline: DateTime.now().add(const Duration(days: 20)),
        publishedAt: DateTime.now().subtract(const Duration(days: 3)),
        url: 'https://www.grants.gov/web/grants/view-opportunity.html?oppId=789012',
        metadata: {'funding_instrument': 'Cooperative Agreement'},
      ),
    ];
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SAM.GOV (Marchés publics fédéraux US)
  // ═══════════════════════════════════════════════════════════════════════════
  Future<List<HubOpportunity>> _fetchSamGov() async {
    // API publique : https://sam.gov/content/opportunities
    await Future.delayed(const Duration(milliseconds: 350));
    
    return [
      HubOpportunity(
        id: 'sam_1',
        type: HubOpportunityType.tender,
        source: HubOpportunitySource.samGov,
        title: 'IT Consulting Services - Embassy Kinshasa',
        description: 'Services de conseil en cybersécurité et infrastructure réseau pour l\'Ambassade des États-Unis à Kinshasa.',
        organization: 'U.S. Department of State',
        country: 'Congo (RDC)',
        city: 'Kinshasa',
        sector: 'Technologie',
        amount: 300000,
        currency: 'USD',
        deadline: DateTime.now().add(const Duration(days: 25)),
        publishedAt: DateTime.now().subtract(const Duration(days: 7)),
        url: 'https://sam.gov/opp/1234567890abcdef',
        metadata: {'naics_code': '541512', 'set_aside': 'Small Business'},
      ),
    ];
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // TED (Tenders Electronic Daily - Union Européenne)
  // ═══════════════════════════════════════════════════════════════════════════
  Future<List<HubOpportunity>> _fetchTed({String? country}) async {
    // API publique : https://ted.europa.eu/TED/main/HomePage.do
    await Future.delayed(const Duration(milliseconds: 450));
    
    return [
      HubOpportunity(
        id: 'ted_1',
        type: HubOpportunityType.tender,
        source: HubOpportunitySource.ted,
        title: 'Fourniture de panneaux solaires - Projet d\'électrification rurale',
        description: 'Marché public pour la fourniture et l\'installation de 10 000 panneaux solaires dans les zones rurales.',
        organization: 'Commission Européenne - DG INTPA',
        country: country ?? 'Congo (RDC)',
        sector: 'Énergie',
        amount: 2000000,
        currency: 'EUR',
        deadline: DateTime.now().add(const Duration(days: 40)),
        publishedAt: DateTime.now().subtract(const Duration(days: 8)),
        url: 'https://ted.europa.eu/udl?uri=TED:NOTICE:123456-2027:TEXT:FR:HTML',
        metadata: {'procedure_type': 'Ouverte', 'cpv_code': '09331000'},
      ),
    ];
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // EVENTBRITE (Événements professionnels)
  // ═══════════════════════════════════════════════════════════════════════════
  Future<List<HubOpportunity>> _fetchEventbrite({String? country}) async {
    // API nécessite une clé (OAuth2)
    await Future.delayed(const Duration(milliseconds: 250));
    
    return [
      HubOpportunity(
        id: 'event_1',
        type: HubOpportunityType.event,
        source: HubOpportunitySource.eventbrite,
        title: 'Africa Tech Summit 2027',
        description: 'Conférence internationale sur l\'innovation technologique en Afrique. Networking, workshops, et pitch sessions.',
        organization: 'Africa Tech Foundation',
        country: 'Kenya',
        city: 'Nairobi',
        sector: 'Technologie',
        amount: 500,
        currency: 'USD',
        deadline: DateTime.now().add(const Duration(days: 60)),
        publishedAt: DateTime.now().subtract(const Duration(days: 15)),
        url: 'https://www.eventbrite.com/e/africa-tech-summit-2027-tickets-123456789',
        metadata: {'format': 'Hybride', 'language': 'Anglais/Français'},
      ),
      HubOpportunity(
        id: 'event_2',
        type: HubOpportunityType.event,
        source: HubOpportunitySource.eventbrite,
        title: 'Forum des Investisseurs Africains',
        description: 'Rencontres B2B entre startups et investisseurs. Opportunités de financement et partenariats stratégiques.',
        organization: 'African Investment Forum',
        country: 'Afrique du Sud',
        city: 'Johannesburg',
        sector: 'Finance',
        amount: 750,
        currency: 'USD',
        deadline: DateTime.now().add(const Duration(days: 90)),
        publishedAt: DateTime.now().subtract(const Duration(days: 20)),
        url: 'https://www.eventbrite.com/e/african-investors-forum-2027-tickets-987654321',
        metadata: {'format': 'Présentiel', 'attendees': '500+'},
      ),
    ];
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // OPENCORPORATES (Données entreprises B2B)
  // ═══════════════════════════════════════════════════════════════════════════
  Future<List<HubOpportunity>> _fetchOpenCorporates({String? country}) async {
    // API publique : https://api.opencorporates.com/
    await Future.delayed(const Duration(milliseconds: 300));
    
    return [
      HubOpportunity(
        id: 'b2b_1',
        type: HubOpportunityType.b2b,
        source: HubOpportunitySource.openCorporates,
        title: 'Nouvelles entreprises enregistrées - Secteur minier',
        description: '15 nouvelles sociétés minières enregistrées ce mois-ci. Opportunités de partenariat et sous-traitance.',
        organization: 'OpenCorporates',
        country: country ?? 'Congo (RDC)',
        sector: 'Mines',
        publishedAt: DateTime.now().subtract(const Duration(days: 1)),
        url: 'https://opencorporates.com/companies?jurisdiction_code=cd&industry=mining',
        metadata: {'new_companies': 15, 'total_active': 234},
      ),
    ];
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // CACHE
  // ═══════════════════════════════════════════════════════════════════════════
  Future<List<HubOpportunity>?> _loadFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString(_cacheKey);
      if (data == null) return null;

      final decoded = jsonDecode(data) as Map<String, dynamic>;
      final timestamp = DateTime.parse(decoded['timestamp'] as String);
      final age = DateTime.now().difference(timestamp);

      if (age > _cacheTtl) {
        await prefs.remove(_cacheKey);
        return null;
      }

      final list = (decoded['opportunities'] as List)
          .map((e) => HubOpportunity.fromJson(e as Map<String, dynamic>))
          .toList();
      return list;
    } catch (e) {
      debugPrint('[HubOpportunities] Cache load error: $e');
      return null;
    }
  }

  Future<void> _saveToCache(List<HubOpportunity> opportunities) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = {
        'timestamp': DateTime.now().toIso8601String(),
        'opportunities': opportunities.map((o) => o.toJson()).toList(),
      };
      await prefs.setString(_cacheKey, jsonEncode(data));
    } catch (e) {
      debugPrint('[HubOpportunities] Cache save error: $e');
    }
  }

  Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cacheKey);
  }
}
