// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/services/ai_visa_service.dart
// 🤖 SERVICE IA — Tavily (recherche web) + Mistral (analyse/réponses)
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:convert';
import 'dart:developer' as dev;

import 'package:http/http.dart' as http;

class AiVisaService {
  AiVisaService({
    required this.tavilyApiKey,
    required this.mistralApiKey,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  final String tavilyApiKey;
  final String mistralApiKey;
  final http.Client _http;

  // ═══════════════════════════════════════════════════════════════════════
  // 🔍 TAVILY — Recherche web temps réel
  // ═══════════════════════════════════════════════════════════════════════

  Future<TavilyResponse> searchVisaInfo({
    required String nationality,
    required String destination,
    required String purpose,
  }) async {
    final query = 'visa requirements $nationality citizens traveling to $destination for $purpose 2027';
    
    try {
      final uri = Uri.parse('https://api.tavily.com/search');
      final resp = await _http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'api_key': tavilyApiKey,
          'query': query,
          'search_depth': 'advanced',
          'include_answer': true,
          'include_raw_content': false,
          'max_results': 5,
          'topic': 'general',
        }),
      );

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        return TavilyResponse.fromJson(data);
      } else {
        throw Exception('Tavily error: ${resp.statusCode}');
      }
    } catch (e) {
      dev.log('tavily search error: $e', name: 'afcon.ai');
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 🧠 MISTRAL — Analyse & génération de réponses
  // ═══════════════════════════════════════════════════════════════════════

  Future<MistralResponse> analyzeVisaRequest({
    required String userMessage,
    required String nationality,
    required String destination,
    TavilyResponse? tavilyContext,
  }) async {
    final systemPrompt = '''
Tu es un expert en visas et immigration pour la CAN 2027 (Kenya, Tanzanie, Ouganda).
Réponds en français, de manière professionnelle et précise.
Base-toi sur les informations fournies et les règles officielles.
Si tu ne sais pas, dis-le clairement.
Format : réponse concise (max 300 mots), avec étapes claires si applicable.
''';

    final userPrompt = '''
Nationalité : $nationality
Destination : $destination
Question : $userMessage

${tavilyContext != null ? 'Contexte web : ${tavilyContext.answer}' : ''}
''';

    try {
      final uri = Uri.parse('https://api.mistral.ai/v1/chat/completions');
      final resp = await _http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $mistralApiKey',
        },
        body: jsonEncode({
          'model': 'mistral-small-latest',
          'messages': [
            {'role': 'system', 'content': systemPrompt},
            {'role': 'user', 'content': userPrompt},
          ],
          'temperature': 0.3,
          'max_tokens': 500,
        }),
      );

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        return MistralResponse.fromJson(data);
      } else {
        throw Exception('Mistral error: ${resp.statusCode}');
      }
    } catch (e) {
      dev.log('mistral error: $e', name: 'afcon.ai');
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 🎯 COMBINÉ : Recherche + Analyse
  // ═══════════════════════════════════════════════════════════════════════

  Future<VisaAiResponse> getVisaAnswer({
    required String userMessage,
    required String nationality,
    required String destination,
    required String purpose,
  }) async {
    // 1) Recherche Tavily
    TavilyResponse? tavilyResult;
    try {
      tavilyResult = await searchVisaInfo(
        nationality: nationality,
        destination: destination,
        purpose: purpose,
      );
    } catch (e) {
      dev.log('tavily failed, continuing without: $e', name: 'afcon.ai');
    }

    // 2) Analyse Mistral
    final mistralResult = await analyzeVisaRequest(
      userMessage: userMessage,
      nationality: nationality,
      destination: destination,
      tavilyContext: tavilyResult,
    );

    return VisaAiResponse(
      tavily: tavilyResult,
      mistral: mistralResult,
      confidence: mistralResult.confidence,
    );
  }

  void dispose() {
    _http.close();
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📦 MODÈLES RÉPONSES
// ═══════════════════════════════════════════════════════════════════════════

class TavilyResponse {
  final String answer;
  final List<TavilyResult> results;
  final String query;

  const TavilyResponse({
    required this.answer,
    required this.results,
    required this.query,
  });

  factory TavilyResponse.fromJson(Map<String, dynamic> json) {
    return TavilyResponse(
      answer: json['answer'] ?? '',
      query: json['query'] ?? '',
      results: (json['results'] as List?)
              ?.map((e) => TavilyResult.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class TavilyResult {
  final String title;
  final String url;
  final String content;
  final double score;

  const TavilyResult({
    required this.title,
    required this.url,
    required this.content,
    required this.score,
  });

  factory TavilyResult.fromJson(Map<String, dynamic> json) {
    return TavilyResult(
      title: json['title'] ?? '',
      url: json['url'] ?? '',
      content: json['content'] ?? '',
      score: (json['score'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class MistralResponse {
  final String content;
  final int tokensUsed;
  final double confidence;

  const MistralResponse({
    required this.content,
    required this.tokensUsed,
    required this.confidence,
  });

  factory MistralResponse.fromJson(Map<String, dynamic> json) {
    final choices = json['choices'] as List? ?? [];
    final content = choices.isNotEmpty
        ? (choices[0]['message']['content'] ?? '')
        : '';
    final usage = json['usage'] as Map<String, dynamic>? ?? {};
    
    return MistralResponse(
      content: content,
      tokensUsed: (usage['total_tokens'] as int?) ?? 0,
      confidence: 0.85, // Mistral ne retourne pas de confidence
    );
  }
}

class VisaAiResponse {
  final TavilyResponse? tavily;
  final MistralResponse mistral;
  final double confidence;

  const VisaAiResponse({
    required this.tavily,
    required this.mistral,
    required this.confidence,
  });
}
