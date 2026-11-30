// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/services/supabase_edge_service.dart
// 🛂 SERVICE EDGE — Appels aux Edge Functions Supabase
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:convert';
import 'dart:developer' as dev;

import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseEdgeService {
  SupabaseEdgeService({required this.supabase});

  final SupabaseClient supabase;

  // ═══════════════════════════════════════════════════════════════════════
  // 🧠 VÉRIFICATION VISA
  // ═══════════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> checkVisa({
    required String nationality,
    required String residence,
    required String purpose,
    required int stayDays,
    required bool hasPassport,
  }) async {
    try {
      final res = await supabase.functions.invoke(
        'visa',
        params: {'action': 'check'},
        body: {
          'nationality': nationality,
          'residence': residence,
          'purpose': purpose,
          'stay_days': stayDays,
          'has_passport': hasPassport,
        },
      );
      return Map<String, dynamic>.from(res.data);
    } catch (e) {
      dev.log('edge check error: $e', name: 'afcon.edge');
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 🤖 RÉPONSE IA (Tavily + Mistral)
  // ═══════════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> getAiAnswer({
    required String nationality,
    required String destination,
    required String message,
    String? requestId,
  }) async {
    try {
      final res = await supabase.functions.invoke(
        'visa',
        params: {'action': 'ai_answer'},
        body: {
          'nationality': nationality,
          'destination': destination,
          'message': message,
          if (requestId != null) 'request_id': requestId,
        },
      );
      return Map<String, dynamic>.from(res.data);
    } catch (e) {
      dev.log('edge ai error: $e', name: 'afcon.edge');
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 📨 DEMANDE D'ASSISTANCE
  // ═══════════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> submitAssistance({
    required String nationality,
    required String email,
    required String phone,
    required String message,
  }) async {
    try {
      final res = await supabase.functions.invoke(
        'visa',
        params: {'action': 'assistance'},
        body: {
          'nationality': nationality,
          'email': email,
          'phone': phone,
          'message': message,
        },
      );
      return Map<String, dynamic>.from(res.data);
    } catch (e) {
      dev.log('edge assistance error: $e', name: 'afcon.edge');
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 📜 HISTORIQUE
  // ═══════════════════════════════════════════════════════════════════════

  Future<List<Map<String, dynamic>>> getHistory() async {
    try {
      final res = await supabase.functions.invoke(
        'visa',
        params: {'action': 'history'},
      );
      final data = res.data as Map<String, dynamic>;
      return List<Map<String, dynamic>>.from(data['history'] ?? []);
    } catch (e) {
      dev.log('edge history error: $e', name: 'afcon.edge');
      return [];
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 📊 STATS (admin)
  // ═══════════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> getStats() async {
    try {
      final res = await supabase.functions.invoke(
        'visa',
        params: {'action': 'stats'},
      );
      return Map<String, dynamic>.from(res.data);
    } catch (e) {
      dev.log('edge stats error: $e', name: 'afcon.edge');
      rethrow;
    }
  }
}
