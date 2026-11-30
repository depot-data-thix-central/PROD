import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/visa_eligibility.dart';

class VisaEligibilityService {
  static const _endpoint =
      'https://<TON_PROJET>.supabase.co/functions/v1/visa-eligibility';

  Future<VisaEligibilityResponse> check({
    required String nationality,
    required String residence,
    required String purpose,
    required int stayDays,
    required bool hasPassport,
  }) async {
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
  }
}
