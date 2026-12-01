// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/widgets/fanzone_media_picker.dart
// 📸 Sélection + envoi d'un média (photo / vidéo) vers Supabase Storage
// Bucket public « fanzone_media » · dossier = uid · qualité d'origine, sans compression
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/fanzone_models.dart';
import 'afcon_ui_kit.dart';
import 'fanzone_strings.dart';

class FanPickedMedia {
  final String url;
  final FanMediaType type;
  const FanPickedMedia(this.url, this.type);
}

class FanZoneMediaPicker {
  FanZoneMediaPicker._();

  static const String bucket = 'fanzone_media';
  static const int maxImageBytes = 10 * 1024 * 1024;
  static const int maxVideoBytes = 50 * 1024 * 1024;

  static const _mime = {
    'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png', 'webp': 'image/webp', 'gif': 'image/gif',
    'mp4': 'video/mp4', 'mov': 'video/quicktime', 'webm': 'video/webm', 'm4v': 'video/x-m4v',
  };

  /// Retourne l'URL publique du média envoyé, ou null (annulation / erreur déjà signalée).
  static Future<FanPickedMedia?> pick(BuildContext context, {required bool video}) async {
    final l = AfcLang.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final db = Supabase.instance.client;
    final uid = db.auth.currentUser?.id;
    if (uid == null) {
      fanSnack(context, l.f('need_login'), error: true);
      return null;
    }
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: video ? const ['mp4', 'mov', 'webm', 'm4v'] : const ['jpg', 'jpeg', 'png', 'webp', 'gif'],
        withData: true,
      );
      if (res == null || res.files.isEmpty) return null;
      final f = res.files.first;
      final ext = (f.extension ?? '').toLowerCase();
      if (!_mime.containsKey(ext)) {
        if (context.mounted) fanSnack(context, l.f('media_bad_type'), error: true);
        return null;
      }
      final bytes = f.bytes ?? (f.path != null ? await File(f.path!).readAsBytes() : null);
      if (bytes == null) {
        if (context.mounted) fanSnack(context, l.f('media_error'), error: true);
        return null;
      }
      if (bytes.length > (video ? maxVideoBytes : maxImageBytes)) {
        if (context.mounted) fanSnack(context, '${l.f('media_too_big')} (max ${video ? 50 : 10} MB)', error: true);
        return null;
      }

      messenger.showSnackBar(SnackBar(
        duration: const Duration(minutes: 3),
        backgroundColor: AfcColors.greenDeep,
        behavior: SnackBarBehavior.floating,
        content: Row(children: [const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)), const SizedBox(width: 12), Text(l.f('media_uploading'), style: const TextStyle(color: Colors.white))]),
      ));

      final path = '$uid/${DateTime.now().millisecondsSinceEpoch}_${bytes.length}.$ext';
      await db.storage.from(bucket).uploadBinary(path, bytes, fileOptions: FileOptions(contentType: _mime[ext]));
      final url = db.storage.from(bucket).getPublicUrl(path);
      messenger.hideCurrentSnackBar();
      return FanPickedMedia(url, video ? FanMediaType.video : FanMediaType.image);
    } catch (e) {
      messenger.hideCurrentSnackBar();
      if (context.mounted) fanSnack(context, '${l.f('media_error')} : ${e.toString().split('\n').first}', error: true);
      return null;
    }
  }
}
