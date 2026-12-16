import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Point d'entree unique pour tous les fichiers (Cloudflare R2).
/// Les URL signees sont emises par l'Edge Function `r2-sign`.
class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  SupabaseClient get _client => Supabase.instance.client;

  Future<Map<String, dynamic>> _call(Map<String, dynamic> body) async {
    final res = await _client.functions
        .invoke('r2-sign', body: body)
        .timeout(const Duration(seconds: 15));

    final data = res.data;

    if (res.status != 200 || data is! Map || data['error'] != null) {
      throw Exception('r2-sign ${res.status}: $data');
    }
    return Map<String, dynamic>.from(data);
  }

  /// Envoie un fichier vers R2.
  /// Retourne l'URL publique (bucket public) ou la cle R2 (bucket prive).
  Future<String> upload({
    required String bucket,
    required String path,
    required Uint8List bytes,
    required String contentType,
  }) async {
    final sign = await _call({
      'action': 'upload',
      'bucket': bucket,
      'path': path,
      'contentType': contentType,
      'size': bytes.length,
    });

    final uploadUrl = sign['uploadUrl'] as String;

    final put = await http
        .put(
          Uri.parse(uploadUrl),
          headers: {'Content-Type': contentType},
          body: bytes,
        )
        .timeout(const Duration(minutes: 10));

    if (put.statusCode < 200 || put.statusCode >= 300) {
      debugPrint('StorageService: PUT failed ${put.statusCode}');
      debugPrint('StorageService: response body = ${put.body}');
      throw Exception('Upload failed (${put.statusCode})');
    }

    return (sign['publicUrl'] as String?) ?? (sign['key'] as String);
  }

  /// URL de lecture : publique directe, ou signee 5 min pour un bucket prive.
  Future<String> urlFor({required String bucket, required String path}) async {
    final r = await _call({'action': 'read', 'bucket': bucket, 'path': path});
    return r['url'] as String;
  }

  Future<void> remove({required String bucket, required String path}) async {
    await _call({'action': 'delete', 'bucket': bucket, 'path': path});
  }
}
