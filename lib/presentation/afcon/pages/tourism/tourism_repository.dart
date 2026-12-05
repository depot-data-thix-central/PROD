// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/tourism/tourism_repository.dart
// 🗄️ Supabase + Providers Tourisme (uploads photos multiples + vidéos)
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'tourism_models.dart';

SupabaseClient get _sb => Supabase.instance.client;
String? get tUid => _sb.auth.currentUser?.id;

typedef TRow = Map<String, dynamic>;

final tourismFilterProvider = StateProvider<TFilter>((_) => const TFilter());

Future<List<TRow>> _fetchApproved(TKind k) async {
  final r = await _sb.from(k.table).select().eq('status', 'approved').order('created_at', ascending: false).limit(150);
  return List<TRow>.from(r);
}

// ─── Catalogue public ───
final tourismCatalogProvider = FutureProvider<TCatalog>((ref) async {
  final res = await Future.wait(TKind.values.map((k) => _fetchApproved(k).catchError((_) => <TRow>[])));
  List<TItem> mk(TKind k) => res[k.index].map((m) => TItem.fromMap(k, m)).toList();
  return TCatalog(
    sites: mk(TKind.site),
    circuits: mk(TKind.circuit),
    guides: mk(TKind.guide),
    activities: mk(TKind.activity),
    agencies: mk(TKind.agency),
    videos: mk(TKind.video),
  );
});

// ─── Hero ───
final tourismHeroProvider = FutureProvider<List<THero>>((ref) async {
  final r = await _sb.from('tourism_hero').select().order('sort').order('created_at');
  return List<TRow>.from(r).map(THero.fromMap).toList();
});

Future<void> tourismHeroAdd(String url) async => _sb.from('tourism_hero').insert({'url': url});
Future<void> tourismHeroDelete(String id) async => _sb.from('tourism_hero').delete().eq('id', id);

// ─── Détail d'une ligne ───
final tourismRowProvider = FutureProvider.family<TRow, (TKind, String)>((ref, a) async {
  return TRow.from(await _sb.from(a.$1.table).select().eq('id', a.$2).single());
});

// ─── Mes offres ───
final tourismMineProvider = FutureProvider.family<List<TRow>, TKind>((ref, k) async {
  final u = tUid;
  if (u == null) return [];
  final r = await _sb.from(k.table).select().eq('owner_id', u).order('created_at', ascending: false);
  return List<TRow>.from(r);
});

// ─── Modération admin (kind, status) ───
final tourismByStatusProvider = FutureProvider.family<List<TRow>, (TKind, String)>((ref, a) async {
  final r = await _sb.from(a.$1.table).select().eq('status', a.$2).order('created_at', ascending: false).limit(100);
  return List<TRow>.from(r);
});

// ─── CRUD ───
Future<void> tourismSave(TKind k, String? id, TRow data, {required bool admin}) async {
  final d = {...data};
  d['status'] = admin ? (d['status'] ?? 'approved') : 'pending';
  if (id == null) {
    await _sb.from(k.table).insert(d);
  } else {
    await _sb.from(k.table).update(d).eq('id', id);
  }
}

Future<void> tourismDelete(TKind k, String id) async => _sb.from(k.table).delete().eq('id', id);
Future<void> tourismSetField(TKind k, String id, String field, dynamic value) async =>
    _sb.from(k.table).update({field: value}).eq('id', id);

void tourismRefresh(WidgetRef ref) {
  ref.invalidate(tourismCatalogProvider);
  ref.invalidate(tourismMineProvider);
  ref.invalidate(tourismByStatusProvider);
  ref.invalidate(tourismRowProvider);
}

// ═══════════════════════════════════════════════════════════════════════════
// 📤 UPLOADS
// ═══════════════════════════════════════════════════════════════════════════

const int kTMaxVideoMb = 50;

class TUploadTooBig implements Exception {
  final int maxMb;
  const TUploadTooBig(this.maxMb);
  @override
  String toString() => 'Fichier trop lourd (max $maxMb Mo)';
}

String _ext(String name, String fallback) {
  final i = name.lastIndexOf('.');
  if (i < 0 || i == name.length - 1) return fallback;
  final e = name.substring(i + 1).toLowerCase();
  return RegExp(r'^[a-z0-9]{2,4}$').hasMatch(e) ? e : fallback;
}

Future<String> _uploadBytes(Uint8List bytes, String folder, String ext, String contentType, int tag) async {
  final path = '$folder/${tUid ?? 'anon'}/${DateTime.now().microsecondsSinceEpoch}_$tag.$ext';
  await _sb.storage.from('tourism').uploadBinary(path, bytes, fileOptions: FileOptions(contentType: contentType, upsert: true));
  return _sb.storage.from('tourism').getPublicUrl(path);
}

/// Une seule photo
Future<String?> tourismPickUpload({String folder = 'misc'}) async {
  final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1800, imageQuality: 82);
  if (x == null) return null;
  final ext = _ext(x.name, 'jpg');
  return _uploadBytes(await x.readAsBytes(), folder, ext, 'image/${ext == 'jpg' ? 'jpeg' : ext}', 0);
}

/// Plusieurs photos d'un coup (sélection multiple)
Future<List<String>> tourismPickUploadMany({String folder = 'misc', int max = 12}) async {
  final xs = await ImagePicker().pickMultiImage(maxWidth: 1800, imageQuality: 82);
  if (xs.isEmpty) return [];
  final take = xs.take(max).toList();
  final uploads = <Future<String>>[
    for (var i = 0; i < take.length; i++)
      () async {
        final ext = _ext(take[i].name, 'jpg');
        return _uploadBytes(await take[i].readAsBytes(), folder, ext, 'image/${ext == 'jpg' ? 'jpeg' : ext}', i);
      }(),
  ];
  return Future.wait(uploads);
}

/// Une vidéo depuis la galerie (50 Mo max)
Future<String?> tourismPickUploadVideo({String folder = 'video'}) async {
  final x = await ImagePicker().pickVideo(source: ImageSource.gallery, maxDuration: const Duration(minutes: 5));
  if (x == null) return null;
  final size = await x.length();
  if (size > kTMaxVideoMb * 1024 * 1024) throw const TUploadTooBig(kTMaxVideoMb);
  final ext = _ext(x.name, 'mp4');
  final mime = switch (ext) {
    'mov' => 'video/quicktime',
    'webm' => 'video/webm',
    'm4v' => 'video/x-m4v',
    '3gp' => 'video/3gpp',
    _ => 'video/mp4',
  };
  return _uploadBytes(await x.readAsBytes(), folder, ext, mime, 0);
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧾 RÉSERVATIONS
// ═══════════════════════════════════════════════════════════════════════════

Future<void> tourismBook({
  required TKind kind,
  required TRow row,
  TRow? guide,
  required DateTime date,
  required int qty,
  required double total,
  required String name,
  required String phone,
  String notes = '',
}) async {
  final provider = (guide ?? row)['owner_id'];
  await _sb.from('tourism_bookings').insert({
    'provider_id': provider,
    'kind': kind.name,
    'ref_id': row['id'],
    'title': row[kind.nameCol],
    'guide_id': guide?['id'],
    'guide_name': guide?['name'],
    'visit_date': date.toIso8601String().substring(0, 10),
    'people': qty,
    'total': total,
    'currency': 'USD',
    'contact_name': name,
    'contact_phone': phone,
    'notes': notes,
  });
}

final tourismMyBookingsProvider = FutureProvider<List<TRow>>((ref) async {
  final u = tUid;
  if (u == null) return [];
  final r = await _sb.from('tourism_bookings').select().eq('user_id', u).order('created_at', ascending: false);
  return List<TRow>.from(r);
});

final tourismIncomingProvider = FutureProvider<List<TRow>>((ref) async {
  final u = tUid;
  if (u == null) return [];
  final r = await _sb.from('tourism_bookings').select().eq('provider_id', u).order('created_at', ascending: false);
  return List<TRow>.from(r);
});

Future<void> tourismBookingStatus(String id, String status) async =>
    _sb.from('tourism_bookings').update({'status': status}).eq('id', id);
