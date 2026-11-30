// lib/presentation/afcon/services/visa_eligibility_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../supabase/supabase_config.dart'; // <-- Import de votre config

class VisaEligibilityService {
  // Récupère automatiquement l'URL Supabase définie dans votre .env
  // ou dans vos variables d'environnement (SUPABASE_URL)
  String get _apiUrl => '${SupabaseConfig.supabaseUrl}/functions/v1/visa-eligibility';

  Future<Map<String, dynamic>> check({
    required String nationality,
    required String residence,
    required String purpose,
    required int stayDays,
    required bool hasPassport,
  }) async {
    // Sécurité : on s'assure que Supabase est configuré
    if (!SupabaseConfig.isInitialized) {
      await SupabaseConfig.initialize();
    }

    try {
      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'Content-Type': 'application/json',
          // On passe la clé Anon de Supabase pour l'authentification de la fonction
          'Authorization': 'Bearer ${SupabaseConfig.anonKey}',
        },
        body: jsonEncode({
          'nationality': nationality,
          'residence': residence,
          'purpose': purpose,
          'stayDays': stayDays,
          'hasPassport': hasPassport,
        }),
      ).timeout(const Duration(seconds: 40));

      if (response.statusCode != 200) {
        throw Exception('Erreur du serveur (Code: ${response.statusCode})');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      await _saveToHistory(nationality, purpose, data['summary'] ?? '');
      return data;
    } catch (e) {
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> _saveToHistory(String nationality, String purpose, String summary) async {
    final prefs = await SharedPreferences.getInstance();
    final history = prefs.getStringList('visa_search_history') ?? [];
    history.insert(0, jsonEncode({
      'date': DateTime.now().toIso8601String(),
      'nationality': nationality,
      'purpose': purpose,
      'summary': summary,
    }));
    if (history.length > 20) history.removeLast();
    await prefs.setStringList('visa_search_history', history);
  }

  Future<List<Map<String, dynamic>>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final history = prefs.getStringList('visa_search_history') ?? [];
    return history.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
  }

  Future<void> submitAssistanceRequest(String message, String nationality) async {
    final prefs = await SharedPreferences.getInstance();
    final requests = prefs.getStringList('visa_assistance_requests') ?? [];
    requests.insert(0, jsonEncode({
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'date': DateTime.now().toIso8601String(),
      'nationality': nationality,
      'message': message,
      'status': 'En attente',
    }));
    await prefs.setStringList('visa_assistance_requests', requests);
    await Future.delayed(const Duration(seconds: 1));
  }

  Future<List<Map<String, dynamic>>> getAssistanceRequests() async {
    final prefs = await SharedPreferences.getInstance();
    final requests = prefs.getStringList('visa_assistance_requests') ?? [];
    return requests.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
  }
}
