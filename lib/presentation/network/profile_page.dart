// lib/presentation/network/profile_page.dart
// ─────────────────────────────────────────────────────────────────────────────
// PROFIL UNIFIÉ THIX — fusion network/profile_page + dashboard.
// Design aligné sur NetworkProHome : blanc/verre dépoli, texte noir/gris.
//
// Onglets (soi)  : Bio · Publications · Parcours · Documents · Photos · Vidéos
//                  Audios · Enregistrés · Galerie privée · Paiements · Sécurité
// Onglets (autre): Bio · Publications · Photos · Vidéos · Audios
//
// Fusionné : cover/avatar upload, certification, follow, chat, QR, partage,
// blocage, signalement, export RGPD, messagerie, galerie privée, épinglés,
// + dashboard : ThixProfile, score complétion, parcours (éditeurs dashboard),
// visibilité publique, documents filtrés, paiements temps réel + reçus PDF,
// sécurité temps réel (biométrie/2FA/journal), CV PDF, déconnexion.
//
// ✅ v2 : Top bar flottante (retour + paramètres + déconnexion) en glassmorphism
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:thix_id/features/network/presentation/providers/user_profile_providers.dart';
import 'package:thix_id/features/network/data/network_service_provider.dart';
import 'package:thix_id/models/network_post.dart';
import 'package:thix_id/models/thix_profile.dart';
import 'package:thix_id/models/certification_tier.dart';
import 'package:thix_id/presentation/certification/widgets/certification_name_badge.dart';
import 'package:thix_id/presentation/network/widgets/post_card.dart';
import 'package:thix_id/services/profile_service.dart';
import 'package:thix_id/services/user_service.dart';
import 'package:thix_id/services/document_service.dart';
import 'package:thix_id/presentation/dashboard/dashboard_editors.dart';
import 'ent_kit.dart';

// ════════════════════════════════════════════════════════════════════════════
// PALETTE NEUTRE (identique à NetworkProHome)
// ════════════════════════════════════════════════════════════════════════════
class _Ui {
  static const Color live = Color(0xFFE5484D);
  static const Color ok = Color(0xFF16A34A);
  static const Color gold = Color(0xFFF59E0B);
  static bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color bg(BuildContext c) => dark(c) ? const Color(0xFF000000) : Colors.white;
  static Color soft(BuildContext c) => dark(c) ? const Color(0xFF1C1C1E) : const Color(0xFFF4F4F5);
  static Color text(BuildContext c) => dark(c) ? Colors.white : const Color(0xFF111111);
  static Color grey(BuildContext c) => dark(c) ? const Color(0xFFA1A1AA) : const Color(0xFF6B6B70);
  static Color line(BuildContext c) => dark(c) ? const Color(0xFF2C2C2E) : const Color(0xFFE8E8EA);
}

class _Glass extends StatelessWidget {
  final Widget child;
  final double radius;
  final double alpha;
  final EdgeInsetsGeometry? padding;
  const _Glass({required this.child, this.radius = Ent.rLg, this.alpha = 0.82, this.padding});
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: _Ui.bg(context).withValues(alpha: alpha),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: _Ui.line(context)),
          ),
          child: Material(type: MaterialType.transparency, child: child),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final double size;
  final String? url;
  final Uint8List? bytes;
  const _Avatar({required this.size, this.url, this.bytes});
  @override
  Widget build(BuildContext context) {
    final fb = Container(color: _Ui.soft(context), child: Icon(Icons.person_rounded, size: size * 0.5, color: _Ui.grey(context)));
    Widget img() {
      if (bytes != null) return Image.memory(bytes!, fit: BoxFit.cover, width: size, height: size);
      if (url != null && url!.isNotEmpty) {
        return CachedNetworkImage(imageUrl: url!, fit: BoxFit.cover, memCacheWidth: (size * 2.5).round(), placeholder: (_, __) => fb, errorWidget: (_, __, ___) => fb);
      }
      return fb;
    }
    return Container(
      width: size, height: size, padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(shape: BoxShape.circle, color: _Ui.bg(context), border: Border.all(color: _Ui.line(context), width: 1.5)),
      child: ClipOval(child: img()),
    );
  }
}

class _V {
  static String sanitize(String? input, {int maxLength = 2000}) {
    if (input == null) return '';
    final text = html_parser.parse(input).body?.text ?? input;
    final clean = text.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '').trim();
    return clean.length > maxLength ? clean.substring(0, maxLength) : clean;
  }
  static void checkImage(PlatformFile f, {required int maxMB}) {
    if (f.size > maxMB * 1024 * 1024) throw Exception('Fichier > $maxMB Mo');
    final ext = (f.extension ?? '').toLowerCase();
    if (!const ['jpg', 'jpeg', 'png', 'webp', 'heic'].contains(ext)) throw Exception('Format image non supporté');
  }
}

String _fmtDate(dynamic iso) {
  final d = DateTime.tryParse('${iso ?? ''}');
  if (d == null) return '';
  const mois = ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'];
  return '${d.day} ${mois[d.month - 1]} ${d.year}';
}

String _money(num v, String cur) => '${v.toStringAsFixed(v.truncateToDouble() == v ? 0 : 2)} $cur';

// ════════════════════════════════════════════════════════════════════════════
// PAGE
// ════════════════════════════════════════════════════════════════════════════
class ProfilePage extends ConsumerStatefulWidget {
  final String? userId;
  const ProfilePage({super.key, this.userId});
  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  final _profileService = ProfileService();
  late final UserService _userService = UserService(Supabase.instance.client);
  late final DocumentService _docService = DocumentService(client: Supabase.instance.client);

  final ScrollController _scroll = ScrollController();
  final ValueNotifier<bool> _showTop = ValueNotifier(false);
  final ValueNotifier<bool> _barsVisible = ValueNotifier(true);
  Timer? _scrollDebounce;

  int _tab = 1;
  bool _grid = false;
  bool _pinnedOnly = false;
  bool _followBusy = false;
  bool _loadingMore = false;
  bool _uploadingAvatar = false;
  bool _uploadingCover = false;
  Uint8List? _avatarBytes, _coverBytes;
  String? _avatarLocalUrl, _coverLocalUrl;

  ThixProfile? _thix;
  bool _thixLoading = true;
  Future<List<Map<String, dynamic>>>? _docsFuture;
  String _docFilter = 'all';
  Future<List<Map<String, dynamic>>>? _galleryFuture;
  Future<List<NetworkPost>>? _savedFuture;
  Map<String, dynamic>? _security;
  Stream<List<Map<String, dynamic>>>? _paymentsStream;
  Stream<List<Map<String, dynamic>>>? _eventsStream;

  String get _myUid => Supabase.instance.client.auth.currentUser?.id ?? '';
  String get _uid => widget.userId ?? _myUid;
  bool get _isOwn => widget.userId == null || widget.userId == _myUid;
  String get _profileUrl => 'https://thix.id/network/profile/$_uid';

  List<String> get _tabs => _isOwn
      ? const ['Bio', 'Publications', 'Parcours', 'Documents', 'Photos', 'Vidéos', 'Audios', 'Enregistrés', 'Galerie privée', 'Paiements', 'Sécurité']
      : const ['Bio', 'Publications', 'Photos', 'Vidéos', 'Audios'];
  String get _tabLabel => _tabs[_tab.clamp(0, _tabs.length - 1)];
  bool get _isPostsTab => const ['Publications', 'Photos', 'Vidéos', 'Audios'].contains(_tabLabel);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _loadThix();
    if (_isOwn && _myUid.isNotEmpty) {
      _docsFuture = _docService.fetchDocuments(_uid, limit: 50);
      _galleryFuture = _loadGallery();
      _savedFuture = ref.read(networkServiceProvider).getSavedPosts();
      _paymentsStream = _userService.streamPayments(_uid);
      _eventsStream = _userService.streamSecurityEvents(_uid);
      _loadSecurity();
      unawaited(_userService.logSecurityEvent('profile_open', 'Ouverture du profil unifié'));
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _showTop.dispose();
    _barsVisible.dispose();
    _scrollDebounce?.cancel();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final pos = _scroll.position;
    _barsVisible.value = pos.pixels <= 80 || pos.userScrollDirection == ScrollDirection.forward;
    _showTop.value = pos.pixels > 900;
    _scrollDebounce?.cancel();
    _scrollDebounce = Timer(const Duration(milliseconds: 150), () {
      if (!mounted || !_scroll.hasClients || !_isPostsTab || _loadingMore) return;
      if (pos.pixels >= pos.maxScrollExtent - 700) {
        final n = ref.read(userPostsProvider(_uid).notifier);
        if (!ref.read(userPostsProvider(_uid)).isLoading && n.hasMore) {
          _loadingMore = true;
          n.loadMore().whenComplete(() { if (mounted) _loadingMore = false; });
        }
      }
    });
  }

  // ─── Données ───
  Future<void> _loadThix() async {
    try {
      final p = await _profileService.fetchPublicProfileByUserId(_uid);
      if (mounted) setState(() { _thix = p; _thixLoading = false; });
    } catch (e) {
      debugPrint('[Profile] thix load: $e');
      if (mounted) setState(() => _thixLoading = false);
    }
  }

  Future<List<Map<String, dynamic>>> _loadGallery() async {
    final res = await Supabase.instance.client.from('private_gallery').select().eq('user_id', _uid).order('created_at', ascending: false).limit(100);
    return (res as List).cast<Map<String, dynamic>>();
  }

  Future<void> _loadSecurity() async {
    try {
      final row = await Supabase.instance.client.from('profiles').select('biometrics_enabled, two_fa_enabled').eq('id', _uid).maybeSingle();
      if (mounted) setState(() => _security = row ?? {'biometrics_enabled': true, 'two_fa_enabled': false});
    } catch (e) {
      debugPrint('[Profile] security load: $e');
      if (mounted) setState(() => _security = {'biometrics_enabled': true, 'two_fa_enabled': false});
    }
  }

  Future<void> _refreshAll() async {
    HapticFeedback.mediumImpact();
    ref.invalidate(userProfileProvider(_uid));
    if (!_isOwn) ref.invalidate(followStatusProvider(_uid));
    await ref.read(userPostsProvider(_uid).notifier).refresh();
    await _loadThix();
    if (_isOwn && mounted) {
      setState(() {
        _docsFuture = _docService.fetchDocuments(_uid, limit: 50);
        _galleryFuture = _loadGallery();
        _savedFuture = ref.read(networkServiceProvider).getSavedPosts();
      });
      await _loadSecurity();
    }
  }

  void _toast(String m, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          Icon(error ? Icons.error_outline_rounded : Icons.check_circle_rounded, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(m, style: const TextStyle(color: Colors.white))),
        ]),
        backgroundColor: error ? _Ui.live : _Ui.text(context),
        behavior: SnackBarBehavior.floating,
        shape: const StadiumBorder(),
      ),
    );
  }

  void _safePush(String path, {Object? extra}) {
    if (!mounted) return;
    try { context.push(path, extra: extra); } catch (e) { debugPrint('[Nav] $e'); }
  }

  // ─── Score de complétion (fusion Trust Index) ───
  (int, List<String>) _completion() {
    final t = _thix;
    if (t == null) return (0, const []);
    var score = 0;
    final missing = <String>[];
    void add(bool ok, int pts, String hint) { ok ? score += pts : missing.add(hint); }
    add((t.photoUrl ?? '').isNotEmpty, 10, 'Ajouter une photo de profil');
    add((t.bio ?? '').isNotEmpty, 10, 'Écrire une bio');
    add((t.profession ?? '').isNotEmpty, 10, 'Renseigner votre profession');
    add((t.contactPhone ?? '').isNotEmpty, 8, 'Ajouter un contact téléphonique');
    add((t.nationality ?? '').isNotEmpty, 6, 'Préciser votre nationalité');
    add((t.residenceCity ?? '').isNotEmpty, 6, 'Préciser votre ville de résidence');
    add((t.dateOfBirth ?? '').isNotEmpty, 5, 'Renseigner votre date de naissance');
    add(t.education.isNotEmpty, 12, 'Ajouter une formation');
    add(t.experience.isNotEmpty, 12, 'Ajouter une expérience');
    add(t.skills.length >= 3, 10, 'Ajouter au moins 3 compétences');
    add(t.languages.isNotEmpty, 5, 'Ajouter une langue');
    add((t.nationalIdNumber ?? '').isNotEmpty, 6, 'Vérifier votre identité nationale');
    return (score.clamp(0, 100), missing);
  }

  // ─── Actions : images ───
  Future<void> _pickImage({required bool isAvatar}) async {
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
      if (picked == null || picked.files.isEmpty) return;
      final f = picked.files.first;
      _V.checkImage(f, maxMB: isAvatar ? 5 : 10);
      if (f.bytes == null) return;
      setState(() { isAvatar ? _uploadingAvatar = true : _uploadingCover = true; });
      final compressed = await FlutterImageCompress.compressWithList(f.bytes!, minWidth: isAvatar ? 512 : 1600, quality: 85);
      if (mounted) setState(() { isAvatar ? _avatarBytes = compressed : _coverBytes = compressed; });
      final path = '$_uid/${DateTime.now().millisecondsSinceEpoch}.jpg';
      final bucket = isAvatar ? 'avatars' : 'covers';
      await Supabase.instance.client.storage.from(bucket).uploadBinary(path, compressed, fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'));
      final url = Supabase.instance.client.storage.from(bucket).getPublicUrl(path);
      await Supabase.instance.client.from('profiles').update({isAvatar ? 'avatar_url' : 'cover_url': url}).eq('id', _uid);
      if (!mounted) return;
      setState(() { isAvatar ? _avatarLocalUrl = url : _coverLocalUrl = url; });
      ref.invalidate(userProfileProvider(_uid));
      _toast(isAvatar ? 'Photo de profil mise à jour' : 'Couverture mise à jour');
    } catch (e) {
      _toast('Échec de l\'upload : $e', error: true);
    } finally {
      if (mounted) setState(() { isAvatar ? _uploadingAvatar = false : _uploadingCover = false; });
    }
  }

  Future<void> _uploadPrivateMedia() async {
    try {
      final picked = await FilePicker.platform.pickFiles(allowMultiple: true, type: FileType.media, withData: true);
      if (picked == null || picked.files.isEmpty) return;
      _toast('Upload de ${picked.files.length} média(s)…');
      for (final f in picked.files) {
        if (f.bytes == null || f.size > 25 * 1024 * 1024) continue;
        final isVideo = const ['mp4', 'mov', 'webm', 'mkv'].contains((f.extension ?? '').toLowerCase());
        Uint8List bytes = f.bytes!;
        if (!isVideo) bytes = await FlutterImageCompress.compressWithList(bytes, minWidth: 1600, quality: 85);
        final safe = f.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
        final path = '$_uid/${DateTime.now().millisecondsSinceEpoch}_$safe';
        await Supabase.instance.client.storage.from('private_gallery').uploadBinary(path, bytes);
        final url = Supabase.instance.client.storage.from('private_gallery').getPublicUrl(path);
        await Supabase.instance.client.from('private_gallery').insert({
          'user_id': _uid, 'media_url': url, 'media_type': isVideo ? 'video' : 'image',
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
      }
      if (mounted) setState(() => _galleryFuture = _loadGallery());
      _toast('Galerie privée mise à jour');
    } catch (e) {
      _toast('Upload impossible : $e', error: true);
    }
  }

  // ─── Actions : social ───
  Future<void> _toggleFollow(bool following) async {
    if (_followBusy) return;
    setState(() => _followBusy = true);
    HapticFeedback.selectionClick();
    try {
      final ns = ref.read(networkServiceProvider);
      following ? await ns.unfollowUser(_uid) : await ns.followUser(_uid);
      ref.invalidate(followStatusProvider(_uid));
      ref.invalidate(userProfileProvider(_uid));
    } catch (e) {
      _toast('Action impossible. Réessayez.', error: true);
    } finally {
      if (mounted) setState(() => _followBusy = false);
    }
  }

  Future<void> _block() async {
    final ok = await _confirm('Bloquer ce profil ?', 'Cette personne ne pourra plus interagir avec vous.');
    if (ok != true) return;
    try {
      await Supabase.instance.client.from('blocked_users').insert({
        'blocker_id': _myUid, 'blocked_id': _uid, 'created_at': DateTime.now().toUtc().toIso8601String(),
      });
      try { await ref.read(networkServiceProvider).unfollowUser(_uid); } catch (_) {}
      _toast('Profil bloqué');
      if (mounted) context.pop();
    } catch (e) {
      _toast('Blocage impossible : $e', error: true);
    }
  }

  Future<void> _report() async {
    const reasons = ['Spam', 'Usurpation d\'identité', 'Contenu inapproprié', 'Harcèlement', 'Autre'];
    String reason = reasons.first;
    final details = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(builder: (c, set) => AlertDialog(
        backgroundColor: _Ui.bg(c),
        title: Text('Signaler ce profil', style: TextStyle(color: _Ui.text(c), fontSize: 16, fontWeight: FontWeight.w800)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final r in reasons)
            RadioListTile<String>(value: r, groupValue: reason, dense: true, activeColor: _Ui.text(c),
              title: Text(r, style: TextStyle(fontSize: 13, color: _Ui.text(c))), onChanged: (v) => set(() => reason = v!)),
          TextField(controller: details, maxLines: 2, maxLength: 300, style: TextStyle(color: _Ui.text(c), fontSize: 13),
            decoration: const InputDecoration(hintText: 'Détails (optionnel)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text('Annuler', style: TextStyle(color: _Ui.grey(c)))),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: _Ui.live), onPressed: () => Navigator.pop(c, true), child: const Text('Signaler')),
        ],
      )),
    );
    if (ok != true) return;
    try {
      await Supabase.instance.client.from('profile_reports').insert({
        'reporter_id': _myUid, 'reported_user_id': _uid, 'reason': reason,
        'details': _V.sanitize(details.text, maxLength: 300), 'status': 'pending',
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
      _toast('Signalement envoyé. Merci.');
    } catch (e) {
      _toast('Signalement impossible : $e', error: true);
    }
  }

  Future<bool?> _confirm(String title, String body) => showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: _Ui.bg(c),
      title: Text(title, style: TextStyle(color: _Ui.text(c), fontSize: 16, fontWeight: FontWeight.w800)),
      content: Text(body, style: TextStyle(color: _Ui.grey(c), fontSize: 13)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text('Annuler', style: TextStyle(color: _Ui.grey(c)))),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: _Ui.text(c), foregroundColor: _Ui.bg(c)),
          onPressed: () => Navigator.pop(c, true), child: const Text('Confirmer')),
      ],
    ),
  );

  // ─── Actions : édition ───
  Future<void> _editBio() async {
    final ctrl = TextEditingController(text: _thix?.bio ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: _Ui.bg(c),
        title: Text('Modifier la bio', style: TextStyle(color: _Ui.text(c), fontSize: 16, fontWeight: FontWeight.w800)),
        content: TextField(controller: ctrl, maxLines: 4, maxLength: 200, autofocus: true,
          style: TextStyle(color: _Ui.text(c), fontSize: 13), decoration: const InputDecoration(hintText: 'Parlez de vous…')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text('Annuler', style: TextStyle(color: _Ui.grey(c)))),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: _Ui.text(c), foregroundColor: _Ui.bg(c)),
            onPressed: () => Navigator.pop(c, true), child: const Text('Enregistrer')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _profileService.updateProfile(userId: _uid, bio: _V.sanitize(ctrl.text, maxLength: 200));
      await _loadThix();
      ref.invalidate(userProfileProvider(_uid));
      _toast('Bio mise à jour');
    } catch (e) {
      _toast('Échec : $e', error: true);
    }
  }

  Future<void> _openProfileEditor() async {
    if (_thix == null) { _toast('Profil en cours de chargement…'); return; }
    HapticFeedback.selectionClick();
    await ProfileEditorSheet.show(context, profile: _thix!, profileService: _profileService, authUser: Supabase.instance.client.auth.currentUser);
    await _loadThix();
    ref.invalidate(userProfileProvider(_uid));
  }

  Future<void> _openEditor(String kind) async {
    if (_thix == null) { _toast('Profil en cours de chargement…'); return; }
    HapticFeedback.selectionClick();
    switch (kind) {
      case 'experience': await ExperienceEditorSheet.show(context, profile: _thix!, profileService: _profileService); break;
      case 'education': await EducationEditorSheet.show(context, profile: _thix!, profileService: _profileService); break;
      case 'skills': await SkillsEditorSheet.show(context, profile: _thix!, profileService: _profileService); break;
    }
    await _loadThix();
  }

  Future<void> _editMessaging() async {
    final current = '${_security?['messaging_preference'] ?? 'everyone'}';
    String value = current;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(builder: (c, set) => AlertDialog(
        backgroundColor: _Ui.bg(c),
        title: Text('Qui peut m\'écrire ?', style: TextStyle(color: _Ui.text(c), fontSize: 16, fontWeight: FontWeight.w800)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final e in {'everyone': 'Tout le monde', 'followers': 'Mes abonnés', 'none': 'Personne'}.entries)
            RadioListTile<String>(value: e.key, groupValue: value, dense: true, activeColor: _Ui.text(c),
              title: Text(e.value, style: TextStyle(fontSize: 13, color: _Ui.text(c))), onChanged: (v) => set(() => value = v!)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text('Annuler', style: TextStyle(color: _Ui.grey(c)))),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: _Ui.text(c), foregroundColor: _Ui.bg(c)),
            onPressed: () => Navigator.pop(c, true), child: const Text('Enregistrer')),
        ],
      )),
    );
    if (ok != true) return;
    try {
      await Supabase.instance.client.from('profiles').update({'messaging_preference': value}).eq('id', _uid);
      _toast('Préférence de messagerie mise à jour');
    } catch (e) {
      _toast('Échec : $e', error: true);
    }
  }

  Future<void> _exportData() async {
    try {
      await Supabase.instance.client.rpc('export_user_data', params: {'p_user_id': _uid});
      _toast('Export lancé — vous recevrez un email.');
    } catch (e) {
      _toast('Export impossible : $e', error: true);
    }
  }

  Future<void> _confirmLogout() async {
    final ok = await _confirm('Se déconnecter ?', 'Vous devrez vous reconnecter pour accéder à votre compte.');
    if (ok != true) return;
    try {
      await Supabase.instance.client.auth.signOut();
      if (mounted) context.go('/');
    } catch (e) {
      _toast('Échec de la déconnexion : $e', error: true);
    }
  }

  void _openSettings() {
    HapticFeedback.selectionClick();
    _safePush('/settings');
  }

  // ─── Actions : sécurité ───
  Future<void> _toggleSecurity(String key, bool value) async {
    final label = key == 'biometrics_enabled' ? 'Biométrie' : 'Double authentification';
    try {
      await Supabase.instance.client.from('profiles').update({key: value}).eq('id', _uid);
      setState(() => _security = {...?_security, key: value});
      unawaited(_userService.logSecurityEvent(key, '$label ${value ? 'activée' : 'désactivée'}'));
      _toast('$label ${value ? 'activée' : 'désactivée'}');
    } catch (e) {
      _toast('Échec : $e', error: true);
    }
  }

  // ─── Partage / QR / CV ───
  void _share(String name) {
    HapticFeedback.selectionClick();
    Share.share('$name sur THIX\n$_profileUrl');
  }

  void _copyLink() {
    Clipboard.setData(ClipboardData(text: _profileUrl));
    _toast('Lien du profil copié');
  }

  void _showQR(String name) {
    HapticFeedback.selectionClick();
    showDialog(
      context: context,
      builder: (c) => Dialog(
        backgroundColor: _Ui.bg(c),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _Ui.text(c))),
            const SizedBox(height: 16),
            Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: QrImageView(data: _profileUrl, version: QrVersions.auto, size: 200, backgroundColor: Colors.white)),
            const SizedBox(height: 12),
            Text('Scannez pour ouvrir ce profil', style: TextStyle(fontSize: 11.5, color: _Ui.grey(c))),
            const SizedBox(height: 8),
            TextButton(onPressed: () => Navigator.pop(c), child: Text('Fermer', style: TextStyle(color: _Ui.text(c), fontWeight: FontWeight.w700))),
          ]),
        ),
      ),
    );
  }

  String _pdfSafe(String? s) => _V.sanitize(s, maxLength: 4000);

  Future<void> _downloadCv() async {
    final t = _thix;
    if (t == null) { _toast('Profil en cours de chargement…'); return; }
    HapticFeedback.selectionClick();
    final doc = pw.Document();
    pw.Widget h(String s) => pw.Padding(padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
      child: pw.Text(s, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColor.fromInt(0xFF111111))));
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      build: (_) => [
        pw.Text(t.displayName, style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
        if ((t.profession ?? '').isNotEmpty) pw.Text(_pdfSafe(t.profession), style: const pw.TextStyle(fontSize: 13, color: PdfColors.grey700)),
        pw.SizedBox(height: 4),
        pw.Text([if ((t.contactPhone ?? '').isNotEmpty) t.contactPhone, if ((t.residenceCity ?? '').isNotEmpty) t.residenceCity, if ((t.nationality ?? '').isNotEmpty) t.nationality, 'THIX ID : ${t.thixId}'].join('  ·  '), style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
        pw.Divider(),
        if ((t.bio ?? '').isNotEmpty) ...[h('Profil'), pw.Text(_pdfSafe(t.bio), style: const pw.TextStyle(fontSize: 10))],
        if (t.experience.isNotEmpty) ...[
          h('Expériences'),
          for (final e in t.experience) pw.Padding(padding: const pw.EdgeInsets.only(bottom: 8), child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(_pdfSafe('${e['title'] ?? e['position'] ?? e['role'] ?? 'Poste'}'), style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
            pw.Text(_pdfSafe('${e['organization'] ?? e['company'] ?? e['org'] ?? ''} · ${e['period'] ?? '${e['start_date'] ?? e['start'] ?? ''} – ${e['end_date'] ?? e['end'] ?? 'Aujourd\'hui'}'}'), style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
            if ((e['tasks'] ?? e['description'] ?? '') != '') pw.Text(_pdfSafe('${e['tasks'] ?? e['description']}'), style: const pw.TextStyle(fontSize: 9)),
          ])),
        ],
        if (t.education.isNotEmpty) ...[
          h('Formations'),
          for (final e in t.education) pw.Padding(padding: const pw.EdgeInsets.only(bottom: 6), child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(_pdfSafe('${e['degree'] ?? e['diploma'] ?? 'Diplôme'}'), style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
            pw.Text(_pdfSafe('${e['institution'] ?? e['school'] ?? ''} · ${e['start_year'] ?? ''} – ${e['end_year'] ?? ''}'), style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
          ])),
        ],
        if (t.skills.isNotEmpty) ...[
          h('Compétences'),
          pw.Wrap(spacing: 6, runSpacing: 4, children: [
            for (final s in t.skills) pw.Container(padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey400), borderRadius: pw.BorderRadius.circular(20)),
              child: pw.Text(_pdfSafe('${s['name'] ?? ''}${(s['level'] ?? '') != '' ? ' · ${s['level']}' : ''}'), style: const pw.TextStyle(fontSize: 9))),
          ]),
        ],
        if (t.languages.isNotEmpty) ...[h('Langues'), pw.Text(t.languages.map(_pdfSafe).join(' · '), style: const pw.TextStyle(fontSize: 10))],
        pw.SizedBox(height: 20),
        pw.Text('Généré par THIX ID — $_profileUrl', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500)),
      ],
    ));
    await Printing.layoutPdf(onLayout: (_) async => doc.save(), name: 'CV_${t.displayName.replaceAll(' ', '_')}.pdf');
  }

  Future<void> _receipt(Map<String, dynamic> tx, String name) async {
    final doc = pw.Document();
    doc.addPage(pw.Page(pageFormat: PdfPageFormat.a5, build: (_) => pw.Padding(
      padding: const pw.EdgeInsets.all(28),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text('REÇU THIX', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.Divider(),
        for (final e in {'Titulaire': name, 'Objet': '${tx['title'] ?? 'Transaction'}', 'Référence': '${tx['tx_ref'] ?? tx['id'] ?? ''}', 'Montant': _money((tx['amount'] as num?) ?? 0, '${tx['currency'] ?? 'USD'}'), 'Méthode': '${tx['method'] ?? '—'}', 'Statut': '${tx['status'] ?? '—'}', 'Date': _fmtDate(tx['created_at'])}.entries)
          pw.Padding(padding: const pw.EdgeInsets.only(bottom: 6), child: pw.Row(children: [
            pw.SizedBox(width: 90, child: pw.Text(e.key, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600))),
            pw.Expanded(child: pw.Text(_pdfSafe(e.value), style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold))),
          ])),
        pw.Spacer(),
        pw.Text('Document généré automatiquement par THIX ID.', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500)),
      ]),
    )));
    await Printing.layoutPdf(onLayout: (_) async => doc.save(), name: 'recu_${tx['tx_ref'] ?? 'thix'}.pdf');
  }

  // ─── Feuilles ───
  void _moreSheet(String name) {
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent,
      builder: (c) => _Glass(
        radius: 24, alpha: 0.94,
        child: SafeArea(child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(color: _Ui.line(c), borderRadius: BorderRadius.circular(4)))),
            const SizedBox(height: 10),
            if (_isOwn) ...[
              _tile(c, Icons.edit_rounded, 'Modifier le profil (identité, résidence…)', _openProfileEditor),
              _tile(c, Icons.picture_as_pdf_rounded, 'Télécharger mon CV', _downloadCv),
              _tile(c, Icons.qr_code_rounded, 'Mon QR code', () => _showQR(name)),
              _tile(c, Icons.ios_share_rounded, 'Partager mon profil', () => _share(name)),
              _tile(c, Icons.link_rounded, 'Copier le lien', _copyLink),
              _tile(c, Icons.chat_bubble_outline_rounded, 'Préférences de messagerie', _editMessaging),
              _tile(c, Icons.download_rounded, 'Exporter mes données (RGPD)', _exportData),
              Divider(color: _Ui.line(c)),
              _tile(c, Icons.logout_rounded, 'Se déconnecter', _confirmLogout, danger: true),
            ] else ...[
              _tile(c, Icons.ios_share_rounded, 'Partager ce profil', () => _share(name)),
              _tile(c, Icons.link_rounded, 'Copier le lien', _copyLink),
              _tile(c, Icons.qr_code_rounded, 'QR code du profil', () => _showQR(name)),
              Divider(color: _Ui.line(c)),
              _tile(c, Icons.flag_outlined, 'Signaler', _report, danger: true),
              _tile(c, Icons.block_rounded, 'Bloquer', _block, danger: true),
            ],
          ]),
        )),
      ),
    );
  }

  Widget _tile(BuildContext c, IconData icon, String label, VoidCallback onTap, {bool danger = false}) {
    final color = danger ? _Ui.live : _Ui.text(c);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color, size: 21),
      title: Text(label, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: color)),
      onTap: () { Navigator.pop(c); HapticFeedback.selectionClick(); onTap(); },
    );
  }

  // ════════════════════════════════════════════════════════════════════════
  // BUILD
  // ════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(userProfileProvider(_uid));
    final u = profileAsync.valueOrNull ?? const <String, dynamic>{};
    final name = '${u['display_name'] ?? _thix?.displayName ?? 'Profil'}';
    final topPad = MediaQuery.of(context).padding.top + 56;

    return Scaffold(
      backgroundColor: _Ui.bg(context),
      body: Stack(children: [
        RefreshIndicator(
          color: _Ui.text(context), backgroundColor: _Ui.bg(context), edgeOffset: topPad,
          onRefresh: _refreshAll,
          child: CustomScrollView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            slivers: [
              SliverToBoxAdapter(child: SizedBox(height: topPad)),
              SliverToBoxAdapter(child: _cover(u)),
              SliverToBoxAdapter(child: _info(u, name)),
              SliverToBoxAdapter(child: _actions(u, name)),
              SliverToBoxAdapter(child: _stats(u)),
              if (_isOwn) SliverToBoxAdapter(child: _completionCard()),
              SliverToBoxAdapter(child: Container(height: 6, color: _Ui.soft(context))),
              SliverPersistentHeader(pinned: true, delegate: _TabsDelegate(
                tabs: _tabs, selected: _tab, isPostsTab: _isPostsTab, grid: _grid,
                pinnedOnly: _pinnedOnly, showPinnedFilter: _tabLabel == 'Publications',
                onSelect: (i) { HapticFeedback.selectionClick(); setState(() { _tab = i; _pinnedOnly = false; }); },
                onToggleGrid: () { HapticFeedback.selectionClick(); setState(() => _grid = !_grid); },
                onPinned: (v) { HapticFeedback.selectionClick(); setState(() => _pinnedOnly = v); },
              )),
              ..._tabSlivers(u),
              const SliverToBoxAdapter(child: SizedBox(height: 120)),
            ],
          ),
        ),
        // Top bar flottante (retour + paramètres + déconnexion)
        _TopBar(
          isOwn: _isOwn,
          onBack: () {
            HapticFeedback.selectionClick();
            context.canPop() ? context.pop() : context.go('/network');
          },
          onSettings: _openSettings,
          onLogout: _confirmLogout,
        ),
        Positioned(right: 14, bottom: MediaQuery.of(context).padding.bottom + 24,
          child: ValueListenableBuilder<bool>(
            valueListenable: _showTop,
            builder: (c, show, _) => show
                ? GestureDetector(
                    onTap: () => _scroll.animateTo(0, duration: const Duration(milliseconds: 350), curve: Curves.easeOut),
                    child: _Glass(radius: 30, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.arrow_upward_rounded, size: 15, color: _Ui.text(c)),
                        const SizedBox(width: 5),
                        Text('Haut de page', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: _Ui.text(c))),
                      ])))
                : const SizedBox.shrink(),
          ),
        ),
      ]),
    );
  }

  // ─── En-tête : cover + avatar ───
  Widget _cover(Map<String, dynamic> u) {
    final coverUrl = _coverLocalUrl ?? '${u['cover_url'] ?? ''}';
    return SizedBox(
      height: 216,
      child: Stack(clipBehavior: Clip.none, children: [
        SizedBox(height: 160, width: double.infinity,
          child: Stack(fit: StackFit.expand, children: [
            if (_coverBytes != null) Image.memory(_coverBytes!, fit: BoxFit.cover)
            else if (coverUrl.isNotEmpty) CachedNetworkImage(imageUrl: coverUrl, fit: BoxFit.cover, memCacheWidth: 1200, errorWidget: (_, __, ___) => Container(color: _Ui.soft(context)))
            else Container(color: _Ui.soft(context)),
            if (_isOwn)
              Positioned(right: 10, bottom: 10,
                child: GestureDetector(
                  onTap: _uploadingCover ? null : () => _pickImage(isAvatar: false),
                  child: _Glass(radius: Ent.rPill, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    child: _uploadingCover
                        ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: _Ui.text(context)))
                        : Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.photo_camera_outlined, size: 15, color: _Ui.text(context)),
                            const SizedBox(width: 5),
                            Text('Couverture', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _Ui.text(context))),
                          ])),
                )),
          ])),
        Positioned(left: 16, bottom: 0,
          child: Stack(children: [
            _Avatar(size: 96, url: _avatarLocalUrl ?? '${u['avatar_url'] ?? ''}', bytes: _avatarBytes),
            if (_isOwn)
              Positioned(right: 0, bottom: 0,
                child: GestureDetector(
                  onTap: _uploadingAvatar ? null : () => _pickImage(isAvatar: true),
                  child: Container(width: 28, height: 28,
                    decoration: BoxDecoration(color: _Ui.text(context), shape: BoxShape.circle, border: Border.all(color: _Ui.bg(context), width: 2)),
                    child: _uploadingAvatar
                        ? Padding(padding: const EdgeInsets.all(6), child: CircularProgressIndicator(strokeWidth: 2, color: _Ui.bg(context)))
                        : Icon(Icons.edit_rounded, size: 13, color: _Ui.bg(context))),
                )),
          ])),
      ]),
    );
  }

  Widget _info(Map<String, dynamic> u, String name) {
    final tier = CertificationTierX.parse(u['certification_tier']);
    final status = CertificationStatusX.parse(u['certification_status']);
    final certified = status == CertificationStatus.approved || status == CertificationStatus.generated || u['is_verified'] == true;
    final profession = '${u['profession'] ?? _thix?.profession ?? ''}';
    final city = _thix?.residenceCity ?? '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Flexible(child: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: -0.4, color: _Ui.text(context)))),
          if (certified) CertificationNameBadge(tier: tier, status: status, showLabel: false, iconSize: 20, padding: const EdgeInsets.only(left: 6)),
        ]),
        const SizedBox(height: 2),
        Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          if (profession.isNotEmpty) Text(profession, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _Ui.grey(context))),
          if ((_thix?.thixId ?? '').isNotEmpty)
            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: _Ui.soft(context), borderRadius: BorderRadius.circular(Ent.rPill)),
              child: Text('@${_thix!.thixId}', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: _Ui.grey(context)))),
          if ((city ?? '').isNotEmpty) Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.place_outlined, size: 12, color: _Ui.grey(context)),
            const SizedBox(width: 2),
            Text(city!, style: TextStyle(fontSize: 11.5, color: _Ui.grey(context))),
          ]),
        ]),
      ]),
    );
  }

  Widget _actions(Map<String, dynamic> u, String name) {
    final following = ref.watch(followStatusProvider(_uid)).valueOrNull ?? false;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(children: [
        if (_isOwn) ...[
          Expanded(child: _pillBtn(Icons.edit_rounded, 'Modifier le profil', primary: true, onTap: _openProfileEditor)),
          const SizedBox(width: 8),
          _pillBtn(Icons.picture_as_pdf_rounded, 'CV', onTap: _downloadCv),
          const SizedBox(width: 8),
          _pillBtn(Icons.qr_code_rounded, '', onTap: () => _showQR(name)),
        ] else ...[
          Expanded(child: _pillBtn(
            following ? Icons.person_remove_outlined : Icons.person_add_alt_1_rounded,
            following ? 'Abonné' : 'Suivre',
            primary: !following, busy: _followBusy,
            onTap: () => _toggleFollow(following),
          )),
          const SizedBox(width: 8),
          Expanded(child: _pillBtn(Icons.chat_bubble_outline_rounded, 'Message', onTap: () => _safePush('/network/chat/$_uid', extra: name))),
          const SizedBox(width: 8),
          _pillBtn(Icons.more_horiz_rounded, '', onTap: () => _moreSheet(name)),
        ],
      ]),
    );
  }

  Widget _pillBtn(IconData icon, String label, {bool primary = false, bool busy = false, VoidCallback? onTap}) {
    final fg = primary ? _Ui.bg(context) : _Ui.text(context);
    return GestureDetector(
      onTap: busy ? null : () { HapticFeedback.selectionClick(); onTap?.call(); },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 40,
        padding: EdgeInsets.symmetric(horizontal: label.isEmpty ? 12 : 14),
        decoration: BoxDecoration(
          color: primary ? _Ui.text(context) : Colors.transparent,
          borderRadius: BorderRadius.circular(Ent.rPill),
          border: Border.all(color: primary ? _Ui.text(context) : _Ui.line(context)),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
          if (busy) SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
          else Icon(icon, size: 16, color: fg),
          if (label.isNotEmpty) ...[
            const SizedBox(width: 6),
            Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: fg))),
          ],
        ]),
      ),
    );
  }

  Widget _stats(Map<String, dynamic> u) {
    Widget stat(String value, String label, VoidCallback? onTap) => Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque, onTap: onTap,
        child: Column(children: [
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: _Ui.text(context))),
          const SizedBox(height: 1),
          Text(label, style: TextStyle(fontSize: 11, color: _Ui.grey(context))),
        ]),
      ),
    );
    final impressions = (u['total_impressions'] as num?)?.toInt() ?? 0;
    final rate = (u['engagement_rate'] as num?)?.toDouble() ?? 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(children: [
        Row(children: [
          stat('${u['followers_count'] ?? 0}', 'Abonnés', () => _safePush('/network/followers/$_uid')),
          Container(width: 1, height: 26, color: _Ui.line(context)),
          stat('${u['following_count'] ?? 0}', 'Abonnements', () => _safePush('/network/following/$_uid')),
          Container(width: 1, height: 26, color: _Ui.line(context)),
          stat('${u['posts_count'] ?? 0}', 'Publications', () => setState(() => _tab = 1)),
        ]),
        if (_isOwn && (impressions > 0 || rate > 0)) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(color: _Ui.soft(context), borderRadius: BorderRadius.circular(Ent.rPill)),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.insights_rounded, size: 15, color: _Ui.text(context)),
              const SizedBox(width: 8),
              Text('$impressions impressions', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: _Ui.text(context))),
              const SizedBox(width: 12),
              Text('${rate.toStringAsFixed(1)} % engagement', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: _Ui.grey(context))),
            ]),
          ),
        ],
      ]),
    );
  }

  Widget _completionCard() {
    if (_thixLoading) return const SizedBox.shrink();
    final (score, missing) = _completion();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: GestureDetector(
        onTap: _openProfileEditor,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: _Ui.bg(context), borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _Ui.line(context)), boxShadow: Ent.shadow(const Color(0xFF0A0A0B), a: 0.05)),
          child: Row(children: [
            SizedBox(width: 52, height: 52, child: CustomPaint(painter: _RingPainter(score / 100, _Ui.text(context), _Ui.line(context)),
              child: Center(child: Text('$score', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: _Ui.text(context)))))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Complétion du profil', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _Ui.text(context))),
              const SizedBox(height: 2),
              Text(missing.isEmpty ? 'Profil complet — excellent !' : missing.first, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: _Ui.grey(context))),
            ])),
            Icon(Icons.chevron_right_rounded, color: _Ui.grey(context)),
          ]),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════════
  // ONGLETS → SLIVERS
  // ════════════════════════════════════════════════════════════════════════
  List<Widget> _tabSlivers(Map<String, dynamic> u) {
    switch (_tabLabel) {
      case 'Bio': return [_box(_bioTab(u))];
      case 'Publications': case 'Photos': case 'Vidéos': case 'Audios': return _postsSlivers();
      case 'Parcours': return [_box(_parcoursTab())];
      case 'Documents': return [_box(_documentsTab())];
      case 'Enregistrés': return _savedSlivers();
      case 'Galerie privée': return [_box(_galleryTab())];
      case 'Paiements': return [_box(_paymentsTab(u))];
      case 'Sécurité': return [_box(_securityTab())];
      default: return [_box(const SizedBox.shrink())];
    }
  }

  Widget _box(Widget child) => SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), child: child));

  Widget _card({required String title, IconData? icon, Widget? action, required List<Widget> children}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: _Ui.bg(context), borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _Ui.line(context)), boxShadow: Ent.shadow(const Color(0xFF0A0A0B), a: 0.04)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (icon != null) ...[Icon(icon, size: 16, color: _Ui.text(context)), const SizedBox(width: 7)],
          Expanded(child: Text(title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: _Ui.text(context)))),
          if (action != null) action!,
        ]),
        const SizedBox(height: 10),
        ...children,
      ]),
    );
  }

  Widget _miniBtn(String label, IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: () { HapticFeedback.selectionClick(); onTap(); },
    child: Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(border: Border.all(color: _Ui.line(context)), borderRadius: BorderRadius.circular(Ent.rPill)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: _Ui.text(context)),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _Ui.text(context))),
      ])),
  );

  Widget _infoRow(String k, String v) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 110, child: Text(k, style: TextStyle(fontSize: 11.5, color: _Ui.grey(context)))),
      Expanded(child: Text(v.isEmpty ? '—' : v, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: _Ui.text(context)))),
    ]),
  );

  Widget _empty(IconData icon, String text, {String? actionLabel, VoidCallback? onAction}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 36),
    child: Column(children: [
      Icon(icon, size: 42, color: _Ui.line(context)),
      const SizedBox(height: 10),
      Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: _Ui.grey(context))),
      if (actionLabel != null) ...[const SizedBox(height: 12), _pillBtn(Icons.add_rounded, actionLabel, primary: true, onTap: onAction)],
    ]),
  );

  // ─── Bio ───
  Widget _bioTab(Map<String, dynamic> u) {
    final bio = _V.sanitize('${u['bio'] ?? _thix?.bio ?? ''}');
    final t = _thix;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _card(title: 'À propos', icon: Icons.info_outline_rounded,
        action: _isOwn ? _miniBtn('Modifier', Icons.edit_rounded, _editBio) : null,
        children: [
          Text(bio.isEmpty ? 'Aucune bio pour le moment.' : bio, style: TextStyle(fontSize: 13, height: 1.45, color: bio.isEmpty ? _Ui.grey(context) : _Ui.text(context))),
          if (t != null && t.languages.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final l in t.languages)
                Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: _Ui.soft(context), borderRadius: BorderRadius.circular(Ent.rPill)),
                  child: Text(l, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _Ui.text(context)))),
            ]),
          ],
        ]),
      if (_isOwn && t != null) ...[
        _card(title: 'Informations professionnelles', icon: Icons.work_outline_rounded, children: [
          _infoRow('Profession', t.profession ?? ''),
          _infoRow('THIX ID', t.thixId),
          _infoRow('Téléphone', t.contactPhone ?? ''),
          _infoRow('Résidence', [t.residenceCity, t.residenceProvince, t.residenceCountry].where((e) => (e ?? '').isNotEmpty).join(', ')),
          _infoRow('Membre depuis', _fmtDate(t.createdAt.toIso8601String())),
        ]),
        _card(title: 'Identité civile (privé)', icon: Icons.lock_outline_rounded, children: [
          _infoRow('Nom complet', t.fullName ?? ''),
          _infoRow('Naissance', '${t.dateOfBirth ?? '—'}${(t.placeOfBirth ?? '').isNotEmpty ? ' · ${t.placeOfBirth}' : ''}'),
          _infoRow('Nationalité', t.nationality ?? ''),
          _infoRow('Contact urgence', '${t.emergencyContactName ?? '—'}${(t.emergencyContactPhone ?? '').isNotEmpty ? ' · ${t.emergencyContactPhone}' : ''}'),
          _miniBtn('Modifier ces informations', Icons.edit_rounded, _openProfileEditor),
        ]),
        _card(title: 'Données & confidentialité', icon: Icons.shield_outlined, children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            _miniBtn('Messagerie', Icons.chat_bubble_outline_rounded, _editMessaging),
            _miniBtn('Exporter (RGPD)', Icons.download_rounded, _exportData),
            _miniBtn('Mon CV PDF', Icons.picture_as_pdf_rounded, _downloadCv),
          ]),
        ]),
      ],
    ]);
  }

  // ─── Publications / Photos / Vidéos / Audios ───
  List<Widget> _postsSlivers() {
    final postsAsync = ref.watch(userPostsProvider(_uid));
    return [postsAsync.when(
      loading: () => SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(strokeWidth: 2.5, color: _Ui.text(context))))),
      error: (e, _) => SliverToBoxAdapter(child: _empty(Icons.error_outline_rounded, 'Erreur : $e', actionLabel: 'Réessayer', onAction: _refreshAll)),
      data: (posts) {
        var displayed = posts;
        if (_tabLabel == 'Publications' && _pinnedOnly) displayed = posts.where((p) => p.isPinned).toList();
        if (_tabLabel == 'Photos') displayed = posts.where((p) => p.hasImages).toList();
        if (_tabLabel == 'Vidéos') displayed = posts.where((p) => p.hasVideos).toList();
        if (_tabLabel == 'Audios') displayed = posts.where((p) => p.hasAudio).toList();
        if (displayed.isEmpty) return SliverToBoxAdapter(child: _empty(Icons.article_outlined, 'Rien à afficher ici pour le moment'));

        Widget card(NetworkPost p) => PostCard(post: p, currentProfileId: _myUid,
          onComment: () => _safePush('/network/comments/${p.id}'),
          onShare: () => Share.share('https://thix.id/network/post/${p.id}'),
          onRefresh: () => ref.read(userPostsProvider(_uid).notifier).refresh());

        if (_grid) {
          return SliverPadding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.55, crossAxisSpacing: 8, mainAxisSpacing: 8),
              delegate: SliverChildBuilderDelegate((c, i) => ClipRRect(borderRadius: BorderRadius.circular(14), child: card(displayed[i])), childCount: displayed.length),
            ),
          );
        }

        final pinned = _tabLabel == 'Publications' && !_pinnedOnly ? displayed.where((p) => p.isPinned).toList() : <NetworkPost>[];
        final normal = pinned.isEmpty ? displayed : displayed.where((p) => !p.isPinned).toList();
        final entries = <(String, NetworkPost?)>[
          if (pinned.isNotEmpty) ('pinned_header', null),
          for (final p in pinned) ('post', p),
          if (pinned.isNotEmpty && normal.isNotEmpty) ('normal_header', null),
          for (final p in normal) ('post', p),
          if (ref.read(userPostsProvider(_uid).notifier).hasMore) ('loader', null),
        ];
        return SliverList.builder(
          itemCount: entries.length,
          itemBuilder: (c, i) {
            final (kind, post) = entries[i];
            switch (kind) {
              case 'pinned_header':
                return Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(children: [Icon(Icons.push_pin_rounded, size: 14, color: _Ui.gold), const SizedBox(width: 6),
                    Text('Épinglés (${pinned.length})', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _Ui.gold))]));
              case 'normal_header':
                return Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Text('Toutes les publications', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _Ui.grey(context))));
              case 'loader':
                return Padding(padding: const EdgeInsets.all(22), child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: _Ui.grey(context)))));
              default:
                return ColoredBox(color: _Ui.bg(c), child: Column(mainAxisSize: MainAxisSize.min, children: [
                  if (i > 0) Container(height: 6, color: _Ui.soft(c)),
                  card(post!),
                ]));
            }
          },
        );
      },
    )];
  }

  // ─── Parcours (dashboard fusionné) ───
  Widget _parcoursTab() {
    if (_thixLoading) return Padding(padding: const EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(strokeWidth: 2.5, color: _Ui.text(context))));
    final t = _thix;
    if (t == null) return _empty(Icons.school_outlined, 'Parcours indisponible');
    final v = t.visibility;

    Future<void> setVis(ThixVisibilitySettings nv) async {
      try { await _profileService.updateVisibility(userId: _uid, visibility: nv); await _loadThix(); }
      catch (e) { _toast('Échec : $e', error: true); }
    }

    Widget visSwitch(String label, bool value, ValueChanged<bool> onChanged) => Row(mainAxisSize: MainAxisSize.min, children: [
      Text('Public', style: TextStyle(fontSize: 10.5, color: _Ui.grey(context))),
      SizedBox(height: 30, child: Switch(value: value, activeColor: _Ui.ok, onChanged: (x) { HapticFeedback.selectionClick(); onChanged(x); })),
    ]);

    Widget entry(String title, String sub, String detail) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 34, height: 34, decoration: BoxDecoration(color: _Ui.soft(context), shape: BoxShape.circle), child: Icon(Icons.bookmark_border_rounded, size: 16, color: _Ui.text(context))),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _Ui.text(context))),
          if (sub.isNotEmpty) Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: _Ui.grey(context))),
          if (detail.isNotEmpty) Text(detail, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, height: 1.35, color: _Ui.text(context))),
        ])),
      ]),
    );

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _card(title: 'Expériences', icon: Icons.work_outline_rounded,
        action: _isOwn ? Row(mainAxisSize: MainAxisSize.min, children: [
          visSwitch('', v.experience, (x) => setVis(v.copyWith(experience: x))),
          const SizedBox(width: 6),
          _miniBtn('Gérer', Icons.edit_rounded, () => _openEditor('experience')),
        ]) : null,
        children: t.experience.isEmpty
            ? [Text('Aucune expérience renseignée.', style: TextStyle(fontSize: 12, color: _Ui.grey(context)))]
            : [for (final e in t.experience.take(10)) entry(
                '${e['title'] ?? e['position'] ?? e['role'] ?? 'Poste'}',
                '${e['organization'] ?? e['company'] ?? e['org'] ?? ''} · ${e['period'] ?? '${e['start_date'] ?? e['start'] ?? ''} – ${e['end_date'] ?? e['end'] ?? ''}'}',
                '${e['tasks'] ?? e['description'] ?? ''}')]),
      _card(title: 'Formations', icon: Icons.school_outlined,
        action: _isOwn ? Row(mainAxisSize: MainAxisSize.min, children: [
          visSwitch('', v.education, (x) => setVis(v.copyWith(education: x))),
          const SizedBox(width: 6),
          _miniBtn('Gérer', Icons.edit_rounded, () => _openEditor('education')),
        ]) : null,
        children: t.education.isEmpty
            ? [Text('Aucune formation renseignée.', style: TextStyle(fontSize: 12, color: _Ui.grey(context)))]
            : [for (final e in t.education.take(10)) entry(
                '${e['degree'] ?? e['diploma'] ?? 'Diplôme'}',
                '${e['institution'] ?? e['school'] ?? ''} · ${e['start_year'] ?? ''} – ${e['end_year'] ?? ''}',
                '${e['description'] ?? ''}')]),
      _card(title: 'Compétences', icon: Icons.bolt_rounded,
        action: _isOwn ? Row(mainAxisSize: MainAxisSize.min, children: [
          visSwitch('', v.skills, (x) => setVis(v.copyWith(skills: x))),
          const SizedBox(width: 6),
          _miniBtn('Gérer', Icons.edit_rounded, () => _openEditor('skills')),
        ]) : null,
        children: t.skills.isEmpty
            ? [Text('Aucune compétence renseignée.', style: TextStyle(fontSize: 12, color: _Ui.grey(context)))]
            : [Wrap(spacing: 8, runSpacing: 8, children: [
                for (final s in t.skills)
                  Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: _Ui.soft(context), borderRadius: BorderRadius.circular(Ent.rPill), border: Border.all(color: _Ui.line(context))),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text('${s['name'] ?? ''}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _Ui.text(context))),
                      if ('${s['level'] ?? ''}'.isNotEmpty) ...[
                        const SizedBox(width: 5),
                        Text('${s['level']}', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: _Ui.grey(context))),
                      ],
                    ])),
              ])]),
    ]);
  }

  // ─── Documents (dashboard fusionné) ───
  Widget _documentsTab() {
    const filters = ['all', 'CIN', 'Passeport', 'Permis', 'Diplôme', 'PreuveAdresse', 'other'];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final f in filters)
          GestureDetector(
            onTap: () { HapticFeedback.selectionClick(); setState(() => _docFilter = f); },
            child: AnimatedContainer(duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
              decoration: BoxDecoration(color: _docFilter == f ? _Ui.text(context) : Colors.transparent,
                borderRadius: BorderRadius.circular(Ent.rPill), border: Border.all(color: _docFilter == f ? _Ui.text(context) : _Ui.line(context))),
              child: Text(f == 'all' ? 'Tous' : f, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: _docFilter == f ? _Ui.bg(context) : _Ui.grey(context)))),
          ),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        _miniBtn('Nouveau document', Icons.upload_file_rounded, _uploadDocument),
        const SizedBox(width: 8),
        _miniBtn('Ouvrir THIX Doc', Icons.folder_open_rounded, () => _safePush('/vault')),
      ]),
      const SizedBox(height: 12),
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _docsFuture,
        builder: (c, snap) {
          if (snap.connectionState != ConnectionState.done) return Padding(padding: const EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(strokeWidth: 2.5, color: _Ui.text(c))));
          var docs = snap.data ?? const <Map<String, dynamic>>[];
          if (_docFilter != 'all') docs = docs.where((d) => '${d['doc_type'] ?? 'other'}'.toLowerCase() == _docFilter.toLowerCase()).toList();
          if (docs.isEmpty) return _empty(Icons.folder_off_outlined, 'Aucun document${_docFilter != 'all' ? ' dans ce filtre' : ''}');
          return Column(children: [
            for (final d in docs.take(50))
              Container(
                margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(border: Border.all(color: _Ui.line(c)), borderRadius: BorderRadius.circular(14)),
                child: Row(children: [
                  Container(width: 38, height: 38, decoration: BoxDecoration(color: _Ui.soft(c), borderRadius: BorderRadius.circular(10)),
                    child: Icon(Icons.description_outlined, size: 18, color: _Ui.text(c))),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${d['title'] ?? d['file_name'] ?? 'Document'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _Ui.text(c))),
                    Text('${d['doc_type'] ?? '—'} · ${_fmtDate(d['created_at'])}', style: TextStyle(fontSize: 10.5, color: _Ui.grey(c))),
                  ])),
                  _statusChip('${d['status'] ?? 'uploaded'}'),
                  IconButton(icon: Icon(Icons.open_in_new_rounded, size: 17, color: _Ui.text(c)),
                    onPressed: () async {
                      try { final url = await _docService.resolveRowDownloadUrl(d); if (url.isNotEmpty) await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication); }
                      catch (e) { _toast('Ouverture impossible : $e', error: true); }
                    }),
                ]),
              ),
          ]);
        },
      ),
    ]);
  }

  Future<void> _uploadDocument() async {
    try {
      final picked = await FilePicker.platform.pickFiles(withData: true);
      if (picked == null || picked.files.isEmpty) return;
      final f = picked.files.first;
      final type = _docFilter == 'all' ? 'OTHER' : _docFilter.toUpperCase();
      _toast('Upload en cours…');
      await _docService.uploadPickedFile(uid: _uid, docId: type, title: f.name, file: f, docType: type);
      if (mounted) setState(() => _docsFuture = _docService.fetchDocuments(_uid, limit: 50));
      _toast('Document ajouté');
    } catch (e) {
      _toast('Upload impossible : $e', error: true);
    }
  }

  Widget _statusChip(String status) {
    final s = status.toLowerCase();
    final (Color fg, Color bg, String label) = switch (s) {
      'success' || 'completed' || 'paid' || 'verified' || 'approved' => (_Ui.ok, _Ui.ok.withValues(alpha: 0.12), 'Validé'),
      'pending' || 'uploaded' || 'processing' => (_Ui.gold, _Ui.gold.withValues(alpha: 0.12), 'En cours'),
      'failed' || 'rejected' || 'refunded' || 'expired' => (_Ui.live, _Ui.live.withValues(alpha: 0.12), 'Échoué'),
      _ => (_Ui.grey(context), _Ui.soft(context), status),
    };
    return Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(Ent.rPill)),
      child: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: fg)));
  }

  // ─── Enregistrés ───
  List<Widget> _savedSlivers() {
    return [SliverToBoxAdapter(child: FutureBuilder<List<NetworkPost>>(
      future: _savedFuture,
      builder: (c, snap) {
        if (snap.connectionState != ConnectionState.done) return Padding(padding: const EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(strokeWidth: 2.5, color: _Ui.text(c))));
        final posts = snap.data ?? const <NetworkPost>[];
        if (posts.isEmpty) return _empty(Icons.bookmark_border_rounded, 'Aucune publication enregistrée');
        return Column(children: [
          for (final p in posts) PostCard(post: p, currentProfileId: _myUid, onRefresh: () => setState(() => _savedFuture = ref.read(networkServiceProvider).getSavedPosts())),
        ]);
      },
    ))];
  }

  // ─── Galerie privée ───
  Widget _galleryTab() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(Icons.lock_outline_rounded, size: 15, color: _Ui.grey(context)),
        const SizedBox(width: 6),
        Expanded(child: Text('Visible uniquement par vous', style: TextStyle(fontSize: 11.5, color: _Ui.grey(context)))),
        _miniBtn('Ajouter', Icons.add_photo_alternate_outlined, _uploadPrivateMedia),
      ]),
      const SizedBox(height: 12),
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _galleryFuture,
        builder: (c, snap) {
          if (snap.connectionState != ConnectionState.done) return Padding(padding: const EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(strokeWidth: 2.5, color: _Ui.text(c))));
          final items = snap.data ?? const <Map<String, dynamic>>[];
          if (items.isEmpty) return _empty(Icons.photo_library_outlined, 'Galerie privée vide', actionLabel: 'Ajouter des médias', onAction: _uploadPrivateMedia);
          return GridView.builder(
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 6, mainAxisSpacing: 6),
            itemCount: items.length,
            itemBuilder: (c, i) {
              final m = items[i];
              final isVideo = '${m['media_type']}' == 'video';
              return GestureDetector(
                onTap: () => showDialog(context: c, builder: (_) => Dialog(backgroundColor: Colors.black, insetPadding: const EdgeInsets.all(12),
                  child: Stack(children: [
                    isVideo
                        ? const Padding(padding: EdgeInsets.all(60), child: Icon(Icons.play_circle_fill_rounded, size: 60, color: Colors.white))
                        : CachedNetworkImage(imageUrl: '${m['media_url']}', fit: BoxFit.contain),
                    Positioned(top: 6, right: 6, child: IconButton(icon: const Icon(Icons.close_rounded, color: Colors.white), onPressed: () => Navigator.pop(c))),
                    Positioned(bottom: 6, right: 6, child: IconButton(icon: const Icon(Icons.delete_outline_rounded, color: Colors.white70),
                      onPressed: () async {
                        Navigator.pop(c);
                        final ok = await _confirm('Supprimer ce média ?', 'Cette action est définitive.');
                        if (ok != true) return;
                        try { await Supabase.instance.client.from('private_gallery').delete().eq('id', m['id']); if (mounted) setState(() => _galleryFuture = _loadGallery()); }
                        catch (e) { _toast('Suppression impossible : $e', error: true); }
                      })),
                  ]))),
                child: ClipRRect(borderRadius: BorderRadius.circular(10),
                  child: Stack(fit: StackFit.expand, children: [
                    if (isVideo) Container(color: _Ui.soft(c), child: Icon(Icons.videocam_rounded, color: _Ui.grey(c)))
                    else CachedNetworkImage(imageUrl: '${m['media_url']}', fit: BoxFit.cover, memCacheWidth: 300),
                    if (isVideo) const Center(child: Icon(Icons.play_circle_fill_rounded, color: Colors.white70, size: 26)),
                  ])),
              );
            },
          );
        },
      ),
    ]);
  }

  // ─── Paiements temps réel (dashboard fusionné) ───
  Widget _paymentsTab(Map<String, dynamic> u) {
    final name = '${u['display_name'] ?? _thix?.displayName ?? 'Utilisateur'}';
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _paymentsStream,
      builder: (c, snap) {
        if (snap.hasError) return _empty(Icons.error_outline_rounded, 'Paiements indisponibles');
        if (!snap.hasData) return Padding(padding: const EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(strokeWidth: 2.5, color: _Ui.text(c))));
        final txs = snap.data!;
        if (txs.isEmpty) return _empty(Icons.receipt_long_outlined, 'Aucune transaction pour le moment');
        final now = DateTime.now();
        double month = 0;
        for (final t in txs) {
          final d = DateTime.tryParse('${t['created_at']}');
          final st = '${t['status']}'.toLowerCase();
          if (d != null && d.month == now.month && d.year == now.year && (st == 'success' || st == 'completed' || st == 'paid')) {
            month += ((t['amount'] as num?) ?? 0).toDouble();
          }
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: _Ui.text(c), borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              Icon(Icons.account_balance_wallet_rounded, color: _Ui.bg(c), size: 22),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Ce mois-ci', style: TextStyle(fontSize: 11, color: _Ui.bg(c).withValues(alpha: 0.7))),
                Text(_money(month, 'USD'), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: _Ui.bg(c))),
              ])),
              Text('${txs.length} transactions', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _Ui.bg(c).withValues(alpha: 0.7))),
            ]),
          ),
          const SizedBox(height: 12),
          for (final t in txs.take(40))
            Container(
              margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(border: Border.all(color: _Ui.line(c)), borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${t['title'] ?? 'Transaction'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _Ui.text(c))),
                  Text('${t['method'] ?? '—'} · ${_fmtDate(t['created_at'])}', style: TextStyle(fontSize: 10.5, color: _Ui.grey(c))),
                ])),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(_money((t['amount'] as num?) ?? 0, '${t['currency'] ?? 'USD'}'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: _Ui.text(c))),
                  const SizedBox(height: 3),
                  _statusChip('${t['status'] ?? '—'}'),
                ]),
                IconButton(tooltip: 'Reçu PDF', icon: Icon(Icons.download_rounded, size: 18, color: _Ui.text(c)), onPressed: () => _receipt(t, name)),
              ]),
            ),
        ]);
      },
    );
  }

  // ─── Sécurité temps réel (dashboard fusionné) ───
  Widget _securityTab() {
    final sec = _security ?? const {'biometrics_enabled': true, 'two_fa_enabled': false};
    Widget toggle(String key, IconData icon, String title, String sub) {
      final value = sec[key] == true;
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(children: [
          Container(width: 38, height: 38, decoration: BoxDecoration(color: _Ui.soft(context), borderRadius: BorderRadius.circular(10)), child: Icon(icon, size: 18, color: _Ui.text(context))),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _Ui.text(context))),
            Text(sub, style: TextStyle(fontSize: 10.5, color: _Ui.grey(context))),
          ])),
          Switch(value: value, activeColor: _Ui.ok, onChanged: (v) { HapticFeedback.selectionClick(); _toggleSecurity(key, v); }),
        ]),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _card(title: 'Protection du compte', icon: Icons.shield_outlined, children: [
        toggle('biometrics_enabled', Icons.fingerprint_rounded, 'Biométrie', 'Déverrouillage par empreinte / visage'),
        toggle('two_fa_enabled', Icons.phonelink_lock_rounded, 'Double authentification (2FA)', 'Code de vérification à chaque connexion'),
        const SizedBox(height: 4),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _miniBtn('Paramètres', Icons.settings_outlined, _openSettings),
          _miniBtn('Exporter mes données', Icons.download_rounded, _exportData),
        ]),
      ]),
      _card(title: 'Journal de sécurité', icon: Icons.history_rounded, children: [
        StreamBuilder<List<Map<String, dynamic>>>(
          stream: _eventsStream,
          builder: (c, snap) {
            if (!snap.hasData) return Padding(padding: const EdgeInsets.all(20), child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: _Ui.grey(c)))));
            final events = snap.data!.take(15).toList();
            if (events.isEmpty) return Text('Aucun événement enregistré.', style: TextStyle(fontSize: 12, color: _Ui.grey(c)));
            return Column(children: [
              for (final e in events)
                Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: Row(children: [
                    Icon(Icons.circle, size: 7, color: '${e['type']}'.contains('fail') ? _Ui.live : _Ui.ok),
                    const SizedBox(width: 9),
                    Expanded(child: Text('${e['label'] ?? e['type'] ?? 'Événement'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _Ui.text(c)))),
                    Text(_fmtDate(e['created_at']), style: TextStyle(fontSize: 10, color: _Ui.grey(c))),
                  ]),
                ),
            ]);
          },
        ),
      ]),
    ]);
  }
}

// ════════════════════════════════════════════════════════════════════════════
// TOP BAR FLOTTANTE (retour + paramètres + déconnexion)
// ════════════════════════════════════════════════════════════════════════════
class _TopBar extends StatelessWidget {
  final bool isOwn;
  final VoidCallback onBack;
  final VoidCallback onSettings;
  final VoidCallback onLogout;

  const _TopBar({
    required this.isOwn,
    required this.onBack,
    required this.onSettings,
    required this.onLogout,
  });

  Widget _circleBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool danger = false,
  }) {
    return Builder(builder: (context) {
      final fg = danger ? _Ui.live : _Ui.text(context);
      return Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _Ui.bg(context).withValues(alpha: 0.55),
                  shape: BoxShape.circle,
                  border: Border.all(color: _Ui.line(context).withValues(alpha: 0.6)),
                ),
                child: Icon(icon, color: fg, size: 19),
              ),
            ),
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Positioned(
      top: top + 8,
      left: 12,
      right: 12,
      child: Row(
        children: [
          _circleBtn(
            icon: Icons.arrow_back_ios_new_rounded,
            label: 'Retour',
            onTap: onBack,
          ),
          const Spacer(),
          if (isOwn) ...[
            _circleBtn(
              icon: Icons.settings_rounded,
              label: 'Paramètres',
              onTap: onSettings,
            ),
            const SizedBox(width: 8),
            _circleBtn(
              icon: Icons.logout_rounded,
              label: 'Déconnexion',
              onTap: onLogout,
              danger: true,
            ),
          ],
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// TAB BAR ÉPINGLÉE EN VERRE (style home)
// ════════════════════════════════════════════════════════════════════════════
class _TabsDelegate extends SliverPersistentHeaderDelegate {
  final List<String> tabs;
  final int selected;
  final bool isPostsTab, grid, pinnedOnly, showPinnedFilter;
  final ValueChanged<int> onSelect;
  final VoidCallback onToggleGrid;
  final ValueChanged<bool> onPinned;
  _TabsDelegate({required this.tabs, required this.selected, required this.isPostsTab, required this.grid,
    required this.pinnedOnly, required this.showPinnedFilter, required this.onSelect, required this.onToggleGrid, required this.onPinned});

  double get _h => 50 + (showPinnedFilter ? 40 : 0);
  @override double get minExtent => _h;
  @override double get maxExtent => _h;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return ClipRect(child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
      child: Container(
        decoration: BoxDecoration(color: _Ui.bg(context).withValues(alpha: 0.86), border: Border(bottom: BorderSide(color: _Ui.line(context)))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(height: 50, child: Row(children: [
            Expanded(child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(children: List.generate(tabs.length, (i) {
                final sel = i == selected;
                return Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: GestureDetector(
                    onTap: () => onSelect(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 170),
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                      decoration: BoxDecoration(color: sel ? _Ui.text(context) : Colors.transparent,
                        borderRadius: BorderRadius.circular(Ent.rPill), border: Border.all(color: sel ? _Ui.text(context) : _Ui.line(context))),
                      child: Text(tabs[i], style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: sel ? _Ui.bg(context) : _Ui.grey(context))),
                    ),
                  ),
                );
              })),
            )),
            if (isPostsTab)
              IconButton(tooltip: grid ? 'Vue liste' : 'Vue grille',
                onPressed: onToggleGrid, icon: Icon(grid ? Icons.view_agenda_rounded : Icons.grid_view_rounded, size: 19, color: _Ui.text(context))),
          ])),
          if (showPinnedFilter)
            SizedBox(height: 40, child: Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 14),
                child: GestureDetector(
                  onTap: () => onPinned(!pinnedOnly),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: pinnedOnly ? _Ui.gold.withValues(alpha: 0.15) : Colors.transparent,
                      borderRadius: BorderRadius.circular(Ent.rPill), border: Border.all(color: pinnedOnly ? _Ui.gold : _Ui.line(context))),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.push_pin_rounded, size: 13, color: pinnedOnly ? _Ui.gold : _Ui.grey(context)),
                      const SizedBox(width: 5),
                      Text('Épinglés uniquement', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: pinnedOnly ? _Ui.gold : _Ui.grey(context))),
                    ]),
                  ),
                ),
              ),
            )),
        ]),
      ),
    ));
  }

  @override
  bool shouldRebuild(covariant _TabsDelegate old) =>
      old.selected != selected || old.grid != grid || old.pinnedOnly != pinnedOnly ||
      old.showPinnedFilter != showPinnedFilter || old.tabs.length != tabs.length || old.isPostsTab != isPostsTab;
}

// ════════════════════════════════════════════════════════════════════════════
// ANNEAU DE SCORE
// ════════════════════════════════════════════════════════════════════════════
class _RingPainter extends CustomPainter {
  final double progress;
  final Color color, track;
  _RingPainter(this.progress, this.color, this.track);
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 3;
    final base = Paint()..style = PaintingStyle.stroke..strokeWidth = 5..color = track;
    final arc = Paint()..style = PaintingStyle.stroke..strokeWidth = 5..strokeCap = StrokeCap.round..color = color;
    canvas.drawCircle(center, radius, base);
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), -1.5708, 6.2832 * progress.clamp(0.0, 1.0), false, arc);
  }
  @override
  bool shouldRepaint(covariant _RingPainter old) => old.progress != progress || old.color != color || old.track != track;
}
