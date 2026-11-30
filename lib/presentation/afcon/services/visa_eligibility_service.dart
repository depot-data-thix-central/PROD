import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/visa_eligibility.dart';

class VisaEligibilityService {
  // ⚠️ REMPLACEZ <TON_PROJET> par votre ID Supabase réel quand il sera prêt.
  // Exemple : 'https://abcdefghijklmnop.supabase.co/functions/v1/visa-eligibility'
  static const _endpoint =
      'https://<TON_PROJET>.supabase.co/functions/v1/visa-eligibility';

  Future<VisaEligibilityResponse> check({
    required String nationality,
    required String residence,
    required String purpose,
    required int stayDays,
    required bool hasPassport,
  }) async {
    // 🛠️ MODE DÉMO (MOCK) : Si l'URL n'est pas configurée, on simule la réponse
    if (_endpoint.contains('<TON_PROJET>')) {
      await Future.delayed(const Duration(seconds: 2)); // Simule le temps de l'IA
      return _mockResponse(nationality, purpose, stayDays);
    }

    // APPEL RÉEL (quand l'URL sera configurée)
    try {
      final r = await http
          .post(
            Uri.parse(_endpoint),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'nationality': nationality,
              'residence': residence,
              'purpose': purpose,
              'stayDays': stayDays,
              'hasPassport': hasPassport,
            }),
          )
          .timeout(const Duration(seconds: 40));

      if (r.statusCode != 200) {
        throw Exception('Erreur serveur (${r.statusCode})');
      }
      return VisaEligibilityResponse.fromJson(
        jsonDecode(r.body) as Map<String, dynamic>,
      );
    } catch (e) {
      throw Exception('Erreur réseau : $e');
    }
  }

  // --- DONNÉES DE DÉMONSTRATION ---
  VisaEligibilityResponse _mockResponse(String nationality, String purpose, int stayDays) {
    return VisaEligibilityResponse(
      summary: "En tant que ressortissant de $nationality, vous êtes éligible à l'eVisa pour les 3 pays hôtes pour un motif de $purpose (séjour de $stayDays jours).",
      results: [
        VisaResult(
          country: 'KE',
          countryName: 'Kenya',
          eligible: true,
          visaType: 'ETA (Electronic Travel Authorization)',
          processingTime: '3 business days',
          cost: 'USD 34',
          stayLimitDays: 90,
          requiredDocuments: [
            'Passeport valide 6+ mois',
            'Billet aller-retour',
            'Réservation d\'hôtel',
            'Photo d\'identité récente'
          ],
          steps: [
            '1. Rendez-vous sur etakenya.go.ke',
            '2. Remplissez le formulaire en ligne',
            '3. Payez les frais de USD 34',
            '4. Recevez l\'ETA par email sous 72h'
          ],
          officialUrl: 'https://www.etakenya.go.ke',
          warnings: ['Demandez l\'ETA au moins 3 jours avant le départ.'],
          confidence: 0.95,
        ),
        VisaResult(
          country: 'TZ',
          countryName: 'Tanzania',
          eligible: true,
          visaType: 'eVisa',
          processingTime: '10 business days',
          cost: 'USD 50',
          stayLimitDays: 90,
          requiredDocuments: [
            'Passeport valide 6+ mois',
            'Billet retour',
            'Preuve de vaccination (fièvre jaune si applicable)'
          ],
          steps: [
            '1. Allez sur immigration.go.tz/e-services',
            '2. Remplissez la demande',
            '3. Téléchargez les documents',
            '4. Payez en ligne'
          ],
          officialUrl: 'https://visa.immigration.go.tz',
          warnings: [],
          confidence: 0.92,
        ),
        VisaResult(
          country: 'UG',
          countryName: 'Uganda',
          eligible: true,
          visaType: 'eVisa',
          processingTime: '2 business days',
          cost: 'USD 50',
          stayLimitDays: 90,
          requiredDocuments: [
            'Passeport valide 6+ mois',
            'Billet retour',
            'Photo d\'identité'
          ],
          steps: [
            '1. Allez sur visas.immigration.go.ug',
            '2. Créez un compte',
            '3. Soumettez la demande',
            '4. Imprimez l\'approbation'
          ],
          officialUrl: 'https://visas.immigration.go.ug',
          warnings: ['Le East Africa Tourist Visa (USD 100) est également disponible pour les 3 pays.'],
          confidence: 0.90,
        ),
      ],
    );
  }
}
