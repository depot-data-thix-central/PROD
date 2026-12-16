// lib/services/image_upload_service.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import 'package:path/path.dart' as path;

import 'storage_service.dart'; // ✅ R2 via upload-proxy + r2-sign

class ImageUploadService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final ImagePicker _picker = ImagePicker();
  final _uuid = const Uuid();

  // ============================================================
  // PICKERS
  // ============================================================

  Future<File?> pickImage({ImageSource source = ImageSource.gallery}) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (image != null) {
        return File(image.path);
      }
      return null;
    } catch (e) {
      debugPrint('[ImageUploadService] pickImage: $e');
      return null;
    }
  }

  Future<List<File>> pickMultipleImages({int maxCount = 5}) async {
    try {
      final List<XFile> images = await _picker.pickMultiImage(
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      return images.take(maxCount).map((x) => File(x.path)).toList();
    } catch (e) {
      debugPrint('[ImageUploadService] pickMultipleImages: $e');
      return [];
    }
  }

  // ============================================================
  // HELPERS
  // ============================================================

  /// Content-Type à partir de l'extension
  String _contentTypeForExtension(String ext) {
    final e = ext.toLowerCase().replaceAll('.', '');
    switch (e) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      case 'heic':
        return 'image/heic';
      case 'bmp':
        return 'image/bmp';
      default:
        return 'image/jpeg';
    }
  }

  /// Supprime un fichier R2 ou legacy Supabase Storage à partir de son URL
  Future<bool> _deleteFromUrl(String url) async {
    try {
      final uri = Uri.parse(url);

      if (url.contains('r2.dev')) {
        // URL publique R2 : https://pub-xxx.r2.dev/<bucket>/<path>
        final fullPath = uri.path.startsWith('/') ? uri.path.substring(1) : uri.path;
        final parts = fullPath.split('/');
        if (parts.length < 2) return false;

        await StorageService.instance.remove(
          bucket: parts.first,
          path: parts.skip(1).join('/'),
        );
        return true;
      }

      if (url.contains('/storage/v1/object/public/')) {
        // Legacy Supabase Storage
        final p = uri.path.replaceFirst('/storage/v1/object/public/', '');
        final bucket = p.split('/').first;
        final filePath = p.replaceFirst('$bucket/', '');
        await _supabase.storage.from(bucket).remove([filePath]);
        return true;
      }

      return false;
    } catch (e) {
      debugPrint('[ImageUploadService] deleteFromUrl error: $e');
      return false;
    }
  }

  // ============================================================
  // UPLOAD
  // ============================================================

  /// Upload une image vers Cloudflare R2 (via StorageService → upload-proxy).
  ///
  /// Retourne l'URL publique R2 :
  /// `https://pub-xxx.r2.dev/<bucket>/<path>`
  Future<String?> uploadImage({
    required File image,
    required String bucket,
    String? folder,
  }) async {
    try {
      final fileExt = path.extension(image.path); // ".jpg", ".png", ...
      final fileName = '${_uuid.v4()}$fileExt';
      final filePath = folder != null ? '$folder/$fileName' : fileName;

      final bytes = await image.readAsBytes();

      final url = await StorageService.instance.upload(
        bucket: bucket,
        path: filePath,
        bytes: bytes,
        contentType: _contentTypeForExtension(fileExt),
      );

      return url;
    } catch (e) {
      debugPrint('[ImageUploadService] uploadImage: $e');
      return null;
    }
  }

  Future<List<String>> uploadMultipleImages({
    required List<File> images,
    required String bucket,
    String? folder,
  }) async {
    final List<String> urls = [];
    for (final image in images) {
      final url = await uploadImage(image: image, bucket: bucket, folder: folder);
      if (url != null) urls.add(url);
    }
    return urls;
  }

  Future<List<String>> uploadProductImages(List<File> images) async {
    return uploadMultipleImages(
      images: images,
      bucket: 'product_images',
      folder: 'products',
    );
  }

  Future<String?> uploadShopImage(File image, {bool isLogo = true}) async {
    return uploadImage(
      image: image,
      bucket: 'shop_images',
      folder: isLogo ? 'logos' : 'covers',
    );
  }

  /// Avatar → path `<uid>/<uuid>.jpg` (respecte `OWNER_ANY` côté upload-proxy)
  Future<String?> uploadAvatar(File image) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return null;
    return uploadImage(
      image: image,
      bucket: 'avatars',
      folder: userId,
    );
  }

  Future<String?> uploadLiveThumbnail(File image) async {
    return uploadImage(
      image: image,
      bucket: 'live_images',
      folder: 'thumbnails',
    );
  }

  Future<String?> uploadMessageImage(File image) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return null;
    return uploadImage(
      image: image,
      bucket: 'message_images',
      folder: userId,
    );
  }

  // ============================================================
  // DELETE
  // ============================================================

  /// Supprime un fichier R2 (ou legacy Supabase Storage) à partir de son URL.
  ///
  /// [bucket] est conservé pour compatibilité : il n'est plus utilisé pour
  /// extraire le chemin (l'URL R2 contient déjà `<bucket>/<path>`).
  Future<bool> deleteImage(String url, String bucket) async {
    return _deleteFromUrl(url);
  }

  // ============================================================
  // COMPRESSION / DIMENSIONS (inchangés)
  // ============================================================

  Future<File> compressImage(File image, {int quality = 85}) async {
    // En prod : utiliser flutter_image_compress
    return image;
  }

  Future<ImageDimensions> getImageDimensions(File image) async {
    // En prod : utiliser package:image
    return const ImageDimensions(0, 0);
  }
}

class ImageDimensions {
  final int width;
  final int height;
  const ImageDimensions(this.width, this.height);
}
