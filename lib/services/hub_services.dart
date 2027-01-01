// lib/services/hub_services.dart
// Services wrapper — réutilise les services existants du dépôt
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/hub_models.dart';
import '../presentation/thix_money/models/wallet_model.dart';
import '../presentation/mon_pays/services/authorities_service.dart';
import '../services/document_service.dart';

// ═══════════════════════════════════════════════════════════════════════════
// WALLET SERVICE (wrapper)
// ═══════════════════════════════════════════════════════════════════════════
class HubWalletService {
  Future<WalletModel?> getWallet() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return null;
    try {
      final res = await Supabase.instance.client
          .from('profiles').select('thix_id').eq('id', user.id).maybeSingle();
      final thixId = res?['thix_id']?.toString() ?? '';
      if (thixId.isEmpty || thixId == 'THIX-PENDING') return null;
      final w = await Supabase.instance.client
          .from('thix_wallets').select().eq('thix_id', thixId).maybeSingle();
      if (w == null) return null;
      return WalletModel.fromJson(Map<String, dynamic>.from(w as Map));
    } catch (_) {
      return null;
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// AUTHORITIES SERVICE (wrapper vers AuthoritiesService existant)
// ═══════════════════════════════════════════════════════════════════════════
class HubAuthoritiesService {
  Future<List<Authority>> fetchActiveAuthorities() async {
    try {
      final service = AuthoritiesService();
      final authorities = await service.getActiveAuthorities();
      // Convertir le modèle Authority de mon_pays vers notre Authority
      return authorities.map((a) => Authority(
        id: a.id,
        name: a.name,
        title: a.title,
        photoUrl: a.imageUrl ?? '',
        country: a.country,
      )).toList();
    } catch (_) {
      return const [];
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// THIDIA SERVICE
// ═══════════════════════════════════════════════════════════════════════════
class HubThidiaService {
  Future<List<ThidiaVideo>> fetchTrendingVideos({int limit = 10}) async {
    try {
      final res = await Supabase.instance.client
          .from('media_content')
          .select('id, title, cover_url, video_url, type, view_count, created_at')
          .order('view_count', ascending: false, nullsFirst: false)
          .limit(limit + 4);
      return (res as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .where((m) => '${m['video_url'] ?? ''}'.isNotEmpty)
          .take(limit)
          .map(ThidiaVideo.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// DOCUMENT SERVICE (wrapper vers DocumentService existant)
// ═══════════════════════════════════════════════════════════════════════════
class HubDocumentService {
  Future<List<Map<String, dynamic>>> fetchDocuments({int limit = 100}) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return const [];
    try {
      final service = DocumentService(client: Supabase.instance.client);
      return await service.fetchDocuments(user.id, limit: limit);
    } catch (_) {
      return const [];
    }
  }
}
