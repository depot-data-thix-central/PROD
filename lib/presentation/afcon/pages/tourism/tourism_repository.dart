// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/tourism/tourism_repository.dart
// 🗄️ Supabase + Providers Tourisme
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'tourism_models.dart';

SupabaseClient get _sb => Supabase.instance.client;
String? get tUid => _sb.auth.currentUser?.id;

typedef TourismRow = Map<String, dynamic>;

final tourismFilterProvider = StateProvider<TFilter>((_) => const TFilter());

Future<List<TourismRow>> _fetchApproved(TKind k) async {
  final r = await _sb.from(k.table).select().eq('status', 'approved').order('created_at', ascending: false).limit(150);
  return List<TourismRow>.from(r);
}

// ─── Catalogue public ───
final tourismCatalogProvider = FutureProvider<TCatalog>((ref) async {
  final res = await Future.wait(TKind.values.map((k) => _fetchApproved(k).catchError((_) => <TourismRow>[])));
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
  return List<TourismRow>.from(r).map(THero.fromMap).toList();
});

Future<void> tourismHeroAdd(String url) async => _sb.from('tourism_hero').insert({'url': url});
Future<void> tourismHeroDelete(String id) async => _sb.from('tourism_hero').delete().eq('id', id);

// ─── Détail d'une ligne ───
final tourismRowProvider = FutureProvider.family<TourismRow, (TKind, String)>((ref, a) async {
  return TourismRow.from(await _sb.from(a.$1.table).select().eq('id', a.$2).single());
});

// ─── Mes offres ───
final tourismMineProvider = FutureProvider.family<List<TourismRow>, TKind>((ref, k) async {
  final u = tUid;
  if (u == null) return [];
  final r = await _sb.from(k.table).select().eq('owner_id', u).order('created_at', ascending: false);
  return List<TourismRow>.from(r);
});

// ─── Modération admin (kind, status) ───
final tourismByStatusProvider = FutureProvider.family<List<TourismRow>, (TKind, String)>((ref, a) async {
  final r = await _sb.from(a.$1.table).select().eq('status', a.$2).order('created_at', ascending: false).limit(100);
  return List<TourismRow>.from(r);
});

// ─── CRUD ───
Future<void> tourismSave(TKind k, String? id, TourismRow data, {required bool admin}) async {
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

// ─── Upload photo (image_picker → bucket "tourism") ───
Future<String?> tourismPickUpload({String folder = 'misc'}) async {
  final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1800, imageQuality: 82);
  if (x == null) return null;
  final bytes = await x.readAsBytes();
  var ext = x.name.contains('.') ? x.name.split('.').last.toLowerCase() : 'jpg';
  if (ext.length > 4) ext = 'jpg';
  final mime = ext == 'jpg' ? 'jpeg' : ext;
  final path = '$folder/${tUid ?? 'anon'}/${DateTime.now().millisecondsSinceEpoch}.$ext';
  await _sb.storage.from('tourism').uploadBinary(path, bytes, fileOptions: FileOptions(contentType: 'image/$mime', upsert: true));
  return _sb.storage.from('tourism').getPublicUrl(path);
}

// ─── Réservations ───
Future<void> tourismBook({
  required TKind kind,
  required TourismRow row,
  TourismRow? guide,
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

final tourismMyBookingsProvider = FutureProvider<List<TourismRow>>((ref) async {
  final u = tUid;
  if (u == null) return [];
  final r = await _sb.from('tourism_bookings').select().eq('user_id', u).order('created_at', ascending: false);
  return List<TourismRow>.from(r);
});

final tourismIncomingProvider = FutureProvider<List<TourismRow>>((ref) async {
  final u = tUid;
  if (u == null) return [];
  final r = await _sb.from('tourism_bookings').select().eq('provider_id', u).order('created_at', ascending: false);
  return List<TourismRow>.from(r);
});

Future<void> tourismBookingStatus(String id, String status) async =>
    _sb.from('tourism_bookings').update({'status': status}).eq('id', id);
