import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  SupabaseClient get _client => Supabase.instance.client;

  Future<String> upload({
    required String bucket,
    required String path,
    required Uint8List bytes,
    required String contentType,
  }) async {
    final session = _client.auth.currentSession;
    if (session == null) throw Exception('Not authenticated');

    final uri = Uri.parse('${_client.functionsUrl}/upload-proxy');
    final req = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer ${session.accessToken}'
      ..headers['apikey'] = _client.supabaseKey
      ..fields['bucket'] = bucket
      ..fields['path'] = path
      ..files.add(http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: path.split('/').last,
        contentType: http.MediaType.parse(contentType),
      ));

    final streamed = await req.send().timeout(const Duration(minutes: 10));
    final body = await streamed.stream.bytesToString();

    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw Exception('upload-proxy ${streamed.statusCode}: $body');
    }

    // La réponse est du JSON { "publicUrl": "...", "key": "..." }
    final match = RegExp(r'"publicUrl"\s*:\s*"([^"]+)"').firstMatch(body);
    if (match != null) return match.group(1)!;

    final keyMatch = RegExp(r'"key"\s*:\s*"([^"]+)"').firstMatch(body);
    if (keyMatch != null) return keyMatch.group(1)!;

    throw Exception('upload-proxy: invalid response $body');
  }

  Future<String> urlFor({required String bucket, required String path}) async {
    final res = await _client.functions.invoke('r2-sign', body: {
      'action': 'read', 'bucket': bucket, 'path': path,
    });
    return (res.data as Map)['url'] as String;
  }

  Future<void> remove({required String bucket, required String path}) async {
    await _client.functions.invoke('r2-sign', body: {
      'action': 'delete', 'bucket': bucket, 'path': path,
    });
  }
}
