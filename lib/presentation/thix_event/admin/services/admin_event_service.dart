// lib/presentation/thix_event/admin/services/admin_event_service.dart
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../providers/admin_stats_model.dart';
import '../core/admin_constants.dart';
import 'package:thix_id/models/event_model.dart';
import 'package:thix_id/models/event_seat.dart';
import 'package:thix_id/services/storage_service.dart'; // ✅ R2 via upload-proxy + r2-sign

class AdminEventService {
  final SupabaseClient _supabase;
  AdminEventService(this._supabase);

  // ============================================================
  // HELPERS
  // ============================================================

  /// Content-Type à partir d'une extension d'image.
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
      default:
        return 'image/jpeg';
    }
  }

  /// Supprime (best-effort) un fichier R2 ou legacy Supabase Storage à partir de son URL.
  Future<void> _deleteMediaFromUrl(String? url) async {
    if (url == null || url.isEmpty) return;
    try {
      final uri = Uri.parse(url);

      if (url.contains('r2.dev')) {
        // URL publique R2 : https://pub-xxx.r2.dev/<bucket>/<path>
        final fullPath = uri.path.startsWith('/') ? uri.path.substring(1) : uri.path;
        final parts = fullPath.split('/');
        if (parts.length >= 2) {
          await StorageService.instance.remove(
            bucket: parts.first,
            path: parts.skip(1).join('/'),
          );
        }
      } else if (url.contains('/storage/v1/object/public/')) {
        // Legacy Supabase Storage
        final path = uri.path.replaceFirst('/storage/v1/object/public/', '');
        final bucket = path.split('/').first;
        final filePath = path.replaceFirst('$bucket/', '');
        await _supabase.storage.from(bucket).remove([filePath]);
      }
    } catch (e) {
      debugPrint('[AdminEventService] deleteMedia error for $url: $e');
    }
  }

  // ===================== 1. DASHBOARD STATS VIA RPC (CRITIQUE) =====================
  Future<AdminStats> getDashboardStats() async {
    try {
      final res = await _supabase.rpc('get_admin_stats').single();
      return AdminStats.fromJson(Map<String, dynamic>.from(res as Map));
    } catch (e) {
      debugPrint('❌ RPC get_admin_stats failed, fallback manual: $e');
      return await _fallbackStats();
    }
  }

  Future<AdminStats> _fallbackStats() async {
    final events = await _supabase.from('events').select('id').limit(1);
    return AdminStats(totalEvents: 0);
  }

  // ===================== 2. EVENTS PAGINÉS - SCALABLE =====================
  Future<List<Event>> getEventsPaginated({
    required int page,
    required int pageSize,
    String? search,
    String? category,
    String? city,
    String orderBy = 'start_date',
    bool ascending = true,
  }) async {
    try {
      final from = page * pageSize;
      final to = from + pageSize - 1;

      var query = _supabase.from('events').select('*');

      if (search != null && search.isNotEmpty) {
        query = query.ilike('title', '%$search%');
      }
      if (category != null && category != 'all') {
        query = query.eq('category', category);
      }
      if (city != null && city != 'all') {
        query = query.eq('city', city);
      }

      final response = await query
          .order(orderBy, ascending: ascending)
          .range(from, to);

      return (response as List).map((e) => Event.fromJson(e)).toList();
    } catch (e) {
      debugPrint('❌ getEventsPaginated error page $page: $e');
      rethrow;
    }
  }

  // ===================== 3. UPSERT EVENT + UPLOAD IMAGE =====================
  Future<Event> upsertEvent(Event event, {Uint8List? imageBytes, Uint8List? bannerBytes}) async {
    try {
      String? imageUrl = event.imageUrl;
      String? bannerUrl = event.bannerUrl;

      // ✅ Upload vers Cloudflare R2 (via StorageService → upload-proxy)
      if (imageBytes != null) {
        imageUrl = await _uploadBytes(
          imageBytes,
          'events/${event.id}_cover_${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
      }
      if (bannerBytes != null) {
        bannerUrl = await _uploadBytes(
          bannerBytes,
          'events/${event.id}_banner_${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
      }

      final data = {
        ...event.toJson(),
        if (imageUrl != null) 'image_url': imageUrl,
        if (bannerUrl != null) 'banner_url': bannerUrl,
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (event.id.isEmpty) {
        data.remove('id');
        final res = await _supabase.from('events').insert(data).select().single();
        return Event.fromJson(res);
      } else {
        final res = await _supabase
            .from('events')
            .update(data)
            .eq('id', event.id)
            .select()
            .single();
        return Event.fromJson(res);
      }
    } catch (e) {
      debugPrint('❌ upsertEvent error: $e');
      rethrow;
    }
  }

  /// Upload un fichier vers Cloudflare R2 (bucket `event-images`) via upload-proxy.
  /// Retourne l'URL publique R2.
  Future<String> _uploadBytes(Uint8List bytes, String path) async {
    final sizeMB = bytes.lengthInBytes / (1024 * 1024);
    if (sizeMB > AdminConstants.maxImageSizeMB) {
      throw Exception(
          'Image trop lourde: ${sizeMB.toStringAsFixed(1)}MB > ${AdminConstants.maxImageSizeMB}MB');
    }

    final ext = path.contains('.') ? path.split('.').last : 'jpg';

    final url = await StorageService.instance.upload(
      bucket: 'event-images',
      path: path,
      bytes: bytes,
      contentType: _contentTypeForExtension(ext),
    );

    debugPrint('[AdminEventService] ✓ Uploaded to R2: $url');
    return url;
  }

  /// ✅ Supprime l'événement ET ses images R2 (image_url, banner_url).
  Future<void> deleteEvent(String id) async {
    // 1) Récupère les URLs média AVANT la suppression
    final List<String> mediaUrls = [];
    try {
      final row = await _supabase
          .from('events')
          .select('image_url, banner_url')
          .eq('id', id)
          .maybeSingle();

      if (row != null) {
        final img = row['image_url']?.toString() ?? '';
        final ban = row['banner_url']?.toString() ?? '';
        if (img.isNotEmpty) mediaUrls.add(img);
        if (ban.isNotEmpty && ban != img) mediaUrls.add(ban);
      }
    } catch (e) {
      debugPrint('[AdminEventService] fetch media before delete: $e');
    }

    // 2) Suppression en cascade (seats, limits, event)
    await _supabase.from('event_seats').delete().eq('event_id', id);
    await _supabase.from('event_booking_limits').delete().eq('event_id', id);
    await _supabase.from('events').delete().eq('id', id);

    // 3) Supprime les fichiers R2 correspondants (best-effort, après succès DB)
    for (final url in mediaUrls.toSet()) {
      await _deleteMediaFromUrl(url);
    }

    debugPrint('[AdminEventService] ✓ Event + media deleted: $id');
  }

  Future<void> updateEventField(String id, Map<String, dynamic> fields) async {
    await _supabase
        .from('events')
        .update({...fields, 'updated_at': DateTime.now().toIso8601String()})
        .eq('id', id);
  }

  // ===================== 4. SEATS - BATCH INSERT & DYNAMIC PRICING =====================

  Future<List<EventSeat>> getSeatMapForAdmin(String eventId) async {
    try {
      final response = await _supabase
          .from('event_seats')
          .select()
          .eq('event_id', eventId)
          .order('row', ascending: true)
          .order('number', ascending: true);

      return (response as List).map((e) => EventSeat.fromJson(e)).toList();
    } catch (e) {
      debugPrint('❌ getSeatMapForAdmin error: $e');
      rethrow;
    }
  }

  Future<void> generateSeatMap({
    required String eventId,
    required int rows,
    required int seatsPerRow,
    required Map<String, dynamic> categoryConfig,
    required Map<String, double> categoryPrices,
    required bool hasCenterAisle,
  }) async {
    if (rows * seatsPerRow > AdminConstants.maxSeatGeneration) {
      throw Exception('Trop de sièges: max ${AdminConstants.maxSeatGeneration}');
    }

    // 1. Supprimer ancien plan
    await _supabase.from('event_seats').delete().eq('event_id', eventId);

    // 2. Métadonnée optionnelle
    try {
      await _supabase
          .from('events')
          .update({'has_center_aisle': hasCenterAisle})
          .eq('id', eventId);
    } catch (e) {
      debugPrint('Info: Impossible de sauvegarder "has_center_aisle"');
    }

    // 3. Générer en mémoire avec le Prix Dynamique
    final List<Map<String, dynamic>> allSeats = [];
    for (int r = 0; r < rows; r++) {
      final rowLetter = String.fromCharCode(65 + r);
      final category = categoryConfig[rowLetter] ?? 'standard';
      final double seatPrice = categoryPrices[category] ?? 10.0;

      for (int n = 1; n <= seatsPerRow; n++) {
        allSeats.add({
          'event_id': eventId,
          'row': rowLetter,
          'number': n,
          'category': category,
          'price': seatPrice,
          'status': 'available',
        });
      }
    }

    // 4. Insert par batch
    for (int i = 0; i < allSeats.length; i += AdminConstants.seatsBatchSize) {
      final batch = allSeats.skip(i).take(AdminConstants.seatsBatchSize).toList();
      await _supabase.from('event_seats').insert(batch);
      debugPrint('✅ Seats batch ${i ~/ AdminConstants.seatsBatchSize + 1} inserted');
    }
  }

  // ===================== 5. BOOKINGS PAGINÉS =====================
  Future<List<Map<String, dynamic>>> getBookingsPaginated({
    required int page,
    required int pageSize,
    String? eventId,
  }) async {
    final from = page * pageSize;
    final to = from + pageSize - 1;

    var query = _supabase
        .from('event_bookings')
        .select('*, events(title, start_date)');

    if (eventId != null) query = query.eq('event_id', eventId);

    final res = await query.order('created_at', ascending: false).range(from, to);
    return List<Map<String, dynamic>>.from(res as List);
  }

  // ===================== 6. LIMITS =====================
  Future<void> upsertBookingLimit(String eventId, Map<String, dynamic> limitData) async {
    await _supabase
        .from('event_booking_limits')
        .upsert({'event_id': eventId, ...limitData});
  }
}
