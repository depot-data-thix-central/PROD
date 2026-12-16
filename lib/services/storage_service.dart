import 'dart:convert';
import 'dart:typed_data';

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
    final res = await _client.functions.invoke(
      'upload-proxy',
      body: {
        'bucket': bucket,
        'path': path,
        'contentType': contentType,
        'file_base64': base64Encode(bytes),
      },
    ).timeout(const Duration(minutes: 10));

    final data = res.data;
    if (res.status != 200 || data is! Map || data['error'] != null) {
      throw Exception('upload-proxy ${res.status}: $data');
    }

    final publicUrl = data['publicUrl'] as String?;
    final key = data['key'] as String?;
    return publicUrl ?? key ?? (throw Exception('upload-proxy: no url returned'));
  }

  Future<String> urlFor({required String bucket, required String path}) async {
    final res = await _client.functions.invoke('r2-sign', body: {
      'action': 'read',
      'bucket': bucket,
      'path': path,
    });
    final data = res.data;
    if (res.status != 200 || data is! Map || data['url'] == null) {
      throw Exception('r2-sign ${res.status}: $data');
    }
    return data['url'] as String;
  }

  Future<void> remove({required String bucket, required String path}) async {
    await _client.functions.invoke('r2-sign', body: {
      'action': 'delete',
      'bucket': bucket,
      'path': path,
    });
  }
}
