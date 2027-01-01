// lib/presentation/network/widgets/post_card_parts.dart
//
// Parties communes de PostCard — THIX HUB.
// ✅ Charte alignée sur NetworkProHome : neutre encre/blanc, verre dépoli,
//    pills rayon 28. Vert = succès uniquement, rouge = danger/live.
// ✅ Micro-animations : press scale, burst, compteurs pop, toasts pills.
// Logique inchangée (cache, optimistic likes, réactions, spaces, vidéo).
import 'dart:async';
import 'dart:collection';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';
import 'package:audioplayers/audioplayers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:thix_id/core/theme/thix_design_policy.dart';
import 'package:thix_id/features/network/data/network_service_provider.dart';
import 'package:thix_id/l10n/app_localizations.dart';
import 'package:thix_id/models/network_post.dart';
import 'package:thix_id/services/media_saver.dart';

// ============================================================================
// PALETTE + THÈME — identique à NetworkProHome (_Ui)
// ============================================================================
class PcMono {
  PcMono._();
  // ✅ Anciens accents verts → encre neutre (context-aware pour le dark mode).
  static Color accent(BuildContext c) => PcTheme.text(c);
  static Color accentDeep(BuildContext c) => PcTheme.text(c);
  static Color accentSoft(BuildContext c) => PcTheme.soft(c);
}

class PcTheme {
  PcTheme._();
  static const Color live = Color(0xFFE5484D);   // danger / live (home)
  static const Color ok = Color(0xFF16A34A);     // succès sémantique (home)
  static const Color gold = Color(0xFFF59E0B);   // compat alias
  static const Color goldDeep = Color(0xFFB54708);
  static bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color card(BuildContext c) => dark(c) ? const Color(0xFF000000) : Colors.white;
  static Color soft(BuildContext c) => dark(c) ? const Color(0xFF1C1C1E) : const Color(0xFFF4F4F5);
  static Color text(BuildContext c) => dark(c) ? Colors.white : const Color(0xFF111111);
  static Color text2(BuildContext c) => dark(c) ? const Color(0xFFA1A1AA) : const Color(0xFF6B6B70);
  static Color line(BuildContext c) => dark(c) ? const Color(0xFF2C2C2E) : const Color(0xFFE8E8EA);
  /// Couleur lisible POSÉE SUR un fond encre (boutons primaires, bande live).
  static Color onText(BuildContext c) => dark(c) ? const Color(0xFF000000) : Colors.white;
}

class PcConfig {
  PcConfig._();
  static const Duration networkTimeout = Duration(seconds: 10);
  static const Duration linkPreviewTimeout = Duration(seconds: 8);
  static const Duration videoThumbTimeout = Duration(seconds: 5);
  static const Duration impressionDebounce = Duration(milliseconds: 500);
  static const Duration contentDebounce = Duration(milliseconds: 100);
  static const Duration followThrottle = Duration(milliseconds: 800);
  static const Duration voteThrottle = Duration(milliseconds: 800);
  static const Duration reportThrottle = Duration(milliseconds: 1500);
  static const Duration repostThrottle = Duration(milliseconds: 1500);
  static const Duration likeVerifyTimeout = Duration(seconds: 6);
  static const Duration countsTtl = Duration(seconds: 45);
  static const Duration cacheTtl = Duration(minutes: 5);
  static const int maxContentChars = 220;
  static const int maxContentLines = 6;
  static const int maxParseDepth = 6;
  static const int maxSanitizedLength = 5000;
  static const int maxReportDetailsLength = 500;
  static const int maxRepostQuoteLength = 500;
  static const int maxPostImages = 6; // ✅ édition : plafond photos
  static const int cacheMaxSize = 50;
  static const int imageRatioCacheMax = 400;
  static const int maxLikersFetched = 5;
  static const int avatarFallbackSize = 256;
  static const int maxVideoFrameFallbacks = 6;
  static const double cardBottomBorderWidth = 0.0;
  static const double cardFirstTopBorderWidth = 0.0;
  static const double rPill = 28; // ✅ rayon pills home
  static const String permalinkBase = 'https://thix.id/network/post/';
  static const String commentsTable = 'post_comments';
  static const double minImageRatio = 0.75;
  static const double maxImageRatio = 1.91;
  static const double videoRatio = 16 / 9;
  static const double twoMediaRatio = 1.6;
  static const double multiMediaRatio = 1.4;
  static const Set<String> knownRedirectDomains = {
    'facebook.com', 'fb.me', 'l.facebook.com', 'share.google', 'goo.gl', 'g.co',
  };
}

class PcLog {
  static const _tag = 'PostCard';
  static void info(String m, [Map<String, Object?>? d]) => _log('INFO', m, d);
  static void warn(String m, [Map<String, Object?>? d]) => _log('WARN', m, d);
  static void error(String m, [Map<String, Object?>? d]) => _log('ERROR', m, d);
  static void _log(String level, String m, Map<String, Object?>? d) {
    if (!kDebugMode && level == 'INFO') return;
    final s = d != null
        ? ' ${d.entries.map((e) => '${e.key}=${e.value}').join(', ')}'
        : '';
    debugPrint('[$_tag][$level] $m$s');
  }
}

// ============================================================================
// VALIDATEURS
// ============================================================================
class PcValidators {
  PcValidators._();
  static final RegExp _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  static final RegExp _privateHost = RegExp(
    r'^(localhost|127\.|0\.|10\.|192\.168\.|169\.254\.|::1$|fc00:|fd00:)',
    caseSensitive: false,
  );

  static String sanitize(String? input,
      {int maxLength = PcConfig.maxSanitizedLength, bool multiline = true}) {
    if (input == null || input.trim().isEmpty) return '';
    final doc = html_parser.parse(input);
    var s = (doc.body?.text ?? input)
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll(RegExp(r'(javascript|data|vbscript):', caseSensitive: false), '')
        .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'), '');
    if (multiline) {
      s = s
          .replaceAll(RegExp(r'[ \t]+\n'), '\n')
          .replaceAll(RegExp(r'\n{3,}'), '\n\n');
    } else {
      s = s.replaceAll(RegExp(r'\s+'), ' ');
    }
    s = s.trim();
    return s.length > maxLength ? s.substring(0, maxLength) : s;
  }

  static String sanitizeLine(String? input, {int maxLength = 200}) =>
      sanitize(input, maxLength: maxLength, multiline: false);

  static bool isValidId(String? id) => id != null && _uuid.hasMatch(id);

  static bool isValidUrl(String url) {
    if (url.length > 2048) return false;
    try {
      final u = Uri.parse(url);
      return (u.scheme == 'http' || u.scheme == 'https') &&
          u.host.isNotEmpty &&
          !u.host.contains('..');
    } catch (_) {
      return false;
    }
  }

  static bool isSafeExternalFetchUrl(String url) {
    if (!isValidUrl(url)) return false;
    return !_privateHost.hasMatch(Uri.tryParse(url)?.host ?? '');
  }

  static bool isValidRichTextUrl(String url) =>
      isValidUrl(url) && !url.toLowerCase().contains('javascript:');

  static bool isValidPollData(Map<String, dynamic>? p) {
    if (p == null) return false;
    final o = p['options'];
    if (o is! List || o.isEmpty) return false;
    return o.every(
        (x) => x is Map && x.containsKey('text') && x.containsKey('votes'));
  }

  static bool isKnownRedirectDomain(String url) {
    final host =
        Uri.tryParse(url)?.host.toLowerCase().replaceFirst('www.', '') ?? '';
    return PcConfig.knownRedirectDomains
        .any((d) => host == d || host.endsWith('.$d'));
  }
}

// ============================================================================
// HELPERS
// ============================================================================
final RegExp kRichContentRegex = RegExp(
  r'\{c:(#[0-9A-Fa-f]{6,8})\}([\s\S]*?)\{c\}|'
  r'\*\*([\s\S]+?)\*\*|'
  r'\*([\s\S]+?)\*|'
  r'(?<![\w@])@([\p{L}\p{N}_]{1,32})|'
  r'(?<![\w#&])#([\p{L}\p{N}_]{1,64})|'
  r'((?:https?:\/\/|www\.)[^\s]+)',
  unicode: true,
);
final RegExp kUrlFinder = RegExp(r'((?:https?:\/\/|www\.)[^\s]+)');
final RegExp kUrlTrailingPunct = RegExp(r'[.,;:!?)\]]+$');

String pcNormalizeUrl(String url) =>
    url.toLowerCase().startsWith('www.') ? 'https://$url' : url;

String pcPlainText(String content) {
  var s = content
      .replaceAll(RegExp(r'\{c:#[0-9A-Fa-f]{6,8}\}'), '')
      .replaceAll('{c}', '');
  s = s.replaceAllMapped(
      RegExp(r'\*\*([\s\S]+?)\*\*'), (m) => m.group(1) ?? '');
  s = s.replaceAllMapped(
      RegExp(r'\*([\s\S]+?)\*'), (m) => m.group(1) ?? '');
  return s.trim();
}

String pcCount(int count) {
  if (count <= 0) return '0';
  if (count >= 1000000) {
    return '${(count / 1000000).toStringAsFixed(1).replaceAll('.', ',')}M';
  }
  if (count >= 1000) {
    return '${(count / 1000).toStringAsFixed(1).replaceAll('.', ',')}K';
  }
  return '$count';
}

bool pcIsVideoUrl(String url) {
  try {
    final path = Uri.parse(url).path.toLowerCase();
    const ext = ['.mp4', '.mov', '.m4v', '.webm', '.avi', '.mkv'];
    return ext.any(path.endsWith) ||
        path.contains('/videos/') ||
        path.contains('/video/');
  } catch (_) {
    return false;
  }
}

String? pcSafeImageUrl(String? url) {
  if (url == null || url.isEmpty) return null;
  return PcValidators.isValidUrl(url) ? url : null;
}

bool pcIsGhostRepost(NetworkPost post) =>
    post.isRepostCard && post.content.trim().toLowerCase() == 'true';

String pcPostLink(String postId) => '${PcConfig.permalinkBase}$postId';

String pcFullDate(DateTime dt) {
  final d = dt.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} · ${two(d.hour)}:${two(d.minute)}';
}

String pcTr(AppLocalizations l10n, String key, String fallback) {
  final v = l10n.t(key);
  return (v.isEmpty || v == key) ? fallback : v;
}

bool _timeagoReady = false;
String pcTimeAgo(BuildContext context, DateTime dt) {
  if (!_timeagoReady) {
    _timeagoReady = true;
    timeago.setLocaleMessages('fr', timeago.FrMessages());
  }
  final code = Localizations.localeOf(context).languageCode;
  return timeago.format(dt.toLocal(), locale: code == 'fr' ? 'fr' : 'en');
}

int pcCacheWidth(BuildContext context, {double fraction = 1}) {
  final w = MediaQuery.sizeOf(context).width *
      MediaQuery.devicePixelRatioOf(context) *
      fraction;
  return w.clamp(300, 1600).round();
}

// ✅ Toast pill identique à la home (fond encre, coins 28).
void pcToast(BuildContext context, String message,
    {Color? bg, int seconds = 2}) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message,
          style: const TextStyle(color: Colors.white, fontSize: 13)),
      backgroundColor: bg ?? const Color(0xFF111111),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PcConfig.rPill)),
      duration: Duration(seconds: seconds),
    ));
}

Future<void> pcCopy(BuildContext context, String text, String message) async {
  HapticFeedback.selectionClick();
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) pcToast(context, message, seconds: 1);
}

Future<void> pcDownloadMedia(BuildContext context, String url) async {
  if (!PcValidators.isValidUrl(url)) return;
  HapticFeedback.selectionClick();
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final isVideo = pcIsVideoUrl(url);
  if (kIsWeb) {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    return;
  }
  final progress = ValueNotifier<double>(0);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      duration: const Duration(minutes: 2),
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF111111),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PcConfig.rPill)),
      content: ValueListenableBuilder<double>(
        valueListenable: progress,
        builder: (_, v, __) => Row(children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
                strokeWidth: 2, value: v > 0 ? v : null, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '${pcTr(l10n, 'post_downloading', 'Téléchargement…')}${v > 0 ? ' ${(v * 100).round()}%' : ''}',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ]),
      ),
    ));
  final result =
      await MediaSaver.save(url, isVideo: isVideo, onProgress: (v) => progress.value = v);
  messenger.hideCurrentSnackBar();
  progress.dispose();
  final ok = result == MediaSaveResult.saved;
  final msg = switch (result) {
    MediaSaveResult.saved => pcTr(
        l10n, 'post_download_saved', 'Enregistré dans votre galerie'),
    MediaSaveResult.denied => pcTr(l10n, 'post_download_denied',
        "Autorisez l'accès aux photos dans les réglages"),
    _ => pcTr(l10n, 'post_download_failed', 'Impossible de télécharger'),
  };
  messenger.showSnackBar(SnackBar(
    content: Text(msg, style: const TextStyle(color: Colors.white)),
    backgroundColor: ok ? PcTheme.ok : PcTheme.live,
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(PcConfig.rPill)),
    duration: const Duration(seconds: 2),
  ));
}

// ============================================================================
// ✅ VERRE DÉPOLI (même recette que EntGlass de la home)
// ============================================================================
class PcGlass extends StatelessWidget {
  final Widget child;
  final double radius;
  final double alpha;
  final EdgeInsetsGeometry? padding;
  const PcGlass({super.key, required this.child, this.radius = 24, this.alpha = 0.94, this.padding});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: PcTheme.card(context).withValues(alpha: alpha),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: PcTheme.line(context)),
          ),
          child: Material(type: MaterialType.transparency, child: child),
        ),
      ),
    );
  }
}

class PcSheetHandle extends StatelessWidget {
  const PcSheetHandle({super.key});
  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          width: 36,
          height: 4,
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
              color: PcTheme.line(context), borderRadius: BorderRadius.circular(4)),
        ),
      );
}

// ============================================================================
// CACHE
// ============================================================================
class _CacheEntry<T> {
  final T value;
  final DateTime timestamp;
  _CacheEntry(this.value) : timestamp = DateTime.now();
}

class PcCounts {
  final int likes;
  final int comments;
  final DateTime at;
  PcCounts(this.likes, this.comments) : at = DateTime.now();
  bool get fresh => DateTime.now().difference(at) < PcConfig.countsTtl;
}

class PcCache {
  PcCache._();
  static final PcCache instance = PcCache._();
  final LinkedHashMap<String, _CacheEntry<List<String>>> _likers = LinkedHashMap();
  final LinkedHashMap<String, _CacheEntry<Map<String, dynamic>>> _linkPreviews = LinkedHashMap();
  final LinkedHashMap<String, _CacheEntry<String>> _videoThumbs = LinkedHashMap();
  final Map<String, double> _imageRatios = {};
  final Map<String, bool> optimisticLikes = {};
  final Map<String, int> optimisticLikeCounts = {};
  final Map<String, bool> optimisticSaves = {};
  final Map<String, bool> optimisticReposts = {};
  final Map<String, int> optimisticRepostCounts = {};
  final Map<String, PcCounts> counts = {};
  final Map<String, String> myReactions = {};

  List<String>? getLikers(String id) => _get(_likers, id);
  void setLikers(String id, List<String> v) => _set(_likers, id, v);
  Map<String, dynamic>? getLinkPreview(String url) => _get(_linkPreviews, url);
  void setLinkPreview(String url, Map<String, dynamic> d) => _set(_linkPreviews, url, d);
  String? getVideoThumb(String url) => _get(_videoThumbs, url);
  void setVideoThumb(String url, String t) => _set(_videoThumbs, url, t);
  double? getImageRatio(String url) => _imageRatios[url];
  void setImageRatio(String url, double r) {
    if (_imageRatios.length >= PcConfig.imageRatioCacheMax) {
      _imageRatios.remove(_imageRatios.keys.first);
    }
    _imageRatios[url] = r;
  }

  void setCounts(String postId, int likes, int comments) {
    if (counts.length > 300) counts.remove(counts.keys.first);
    counts[postId] = PcCounts(likes, comments);
  }

  T? _get<T>(LinkedHashMap<String, _CacheEntry<T>> map, String key) {
    final e = map[key];
    if (e == null) return null;
    if (DateTime.now().difference(e.timestamp) > PcConfig.cacheTtl) {
      map.remove(key);
      return null;
    }
    map.remove(key);
    map[key] = e;
    return e.value;
  }

  void _set<T>(LinkedHashMap<String, _CacheEntry<T>> map, String key, T value) {
    if (map.length >= PcConfig.cacheMaxSize) map.remove(map.keys.first);
    map[key] = _CacheEntry(value);
  }
}

// ============================================================================
// RÉACTIONS
// ============================================================================
const List<MapEntry<String, String>> pcReactions = [
  MapEntry('like', '👍'),
  MapEntry('love', '❤️'),
  MapEntry('haha', '😂'),
  MapEntry('wow', '😮'),
  MapEntry('fire', '🔥'),
];

String? pcReactionEmoji(String? code) {
  if (code == null) return null;
  for (final r in pcReactions) {
    if (r.key == code) return r.value;
  }
  return null;
}

class PcReactionPicker {
  PcReactionPicker._();
  static Future<String?> show(BuildContext context, Rect anchor) {
    return showGeneralDialog<String>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'reactions',
      barrierColor: Colors.black12,
      transitionDuration: const Duration(milliseconds: 170),
      pageBuilder: (ctx, _, __) {
        final size = MediaQuery.sizeOf(ctx);
        final w = pcReactions.length * 46.0 + 16;
        final double left =
            anchor.left.clamp(8.0, max(8.0, size.width - w - 8)).toDouble();
        final double top = max(anchor.top - 60, 48.0).toDouble();
        return Stack(children: [
          Positioned(left: left, top: top, child: const _ReactionPill())
        ]);
      },
      transitionBuilder: (ctx, anim, _, child) => FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
          alignment: Alignment.bottomLeft,
          child: child,
        ),
      ),
    );
  }
}

class _ReactionPill extends StatelessWidget {
  const _ReactionPill();
  @override
  Widget build(BuildContext context) {
    // ✅ verre dépoli home
    return PcGlass(
      radius: 28,
      alpha: 0.92,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (final r in pcReactions)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              Navigator.of(context).pop(r.key);
            },
            child: SizedBox(
              width: 46,
              height: 42,
              child: Center(
                  child: Text(r.value, style: const TextStyle(fontSize: 26))),
            ),
          ),
      ]),
    );
  }
}

// ============================================================================
// POST ORIGINAL D'UN REPOST
// ============================================================================
final _originalPostProvider =
    FutureProvider.autoDispose.family<NetworkPost?, String>((ref, postId) async {
  ref.keepAlive();
  try {
    return await ref
        .read(networkServiceProvider)
        .getPostById(postId)
        .timeout(PcConfig.networkTimeout);
  } catch (e) {
    PcLog.warn('original post load failed', {'postId': postId, 'error': '$e'});
    return null;
  }
});

// ============================================================================
// STATE NOTIFIER — compteurs réels + like optimiste
// ============================================================================
final postItemProvider =
    StateNotifierProvider.autoDispose<PostItemNotifier, NetworkPost>(
  (ref) => throw UnimplementedError(
    'postItemProvider doit être surchargé par PostCard',
  ),
);

class PostItemNotifier extends StateNotifier<NetworkPost> {
  PostItemNotifier(NetworkPost post, this.ref) : super(post) {
    final c = PcCache.instance;
    var liked = post.isLiked;
    var likes = post.likesCount;
    var comments = post.commentsCount;
    var saved = post.isSaved;
    var reposted = post.isReposted;
    var reposts = post.repostsCount;

    final hasOptLike = c.optimisticLikes.containsKey(post.id);
    if (hasOptLike) {
      liked = c.optimisticLikes[post.id]!;
      likes = c.optimisticLikeCounts[post.id] ?? likes;
    }
    final cn = c.counts[post.id];
    if (cn != null) {
      likes = cn.likes;
      comments = cn.comments;
    }
    if (liked && likes < 1) likes = 1;
    if (c.optimisticSaves.containsKey(post.id)) {
      saved = c.optimisticSaves[post.id]!;
    }
    if (c.optimisticReposts.containsKey(post.id)) {
      reposted = c.optimisticReposts[post.id]!;
      reposts = c.optimisticRepostCounts[post.id] ?? reposts;
    }
    state = state.copyWith(
      isLiked: liked,
      likesCount: likes,
      commentsCount: comments,
      isSaved: saved,
      isReposted: reposted,
      repostsCount: reposts,
    );
    if (_isAuthenticated && !hasOptLike) _verifyLikeStatusFromServer(post.id);
    refreshCounts();
  }

  final Ref ref;
  bool _likeBusy = false;
  bool _isDisposed = false;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  bool get _isAuthenticated =>
      Supabase.instance.client.auth.currentUser != null;

  Future<int?> _count(String table, String col, String postId) async {
    try {
      final res = await Supabase.instance.client
          .from(table)
          .select(col)
          .eq('post_id', postId)
          .count(CountOption.exact)
          .timeout(PcConfig.networkTimeout);
      return res.count;
    } catch (e) {
      PcLog.warn('count failed', {'table': table, 'error': '$e'});
      return null;
    }
  }

  Future<void> refreshCounts({bool force = false}) async {
    if (_isDisposed) return;
    final id = state.id;
    final cached = PcCache.instance.counts[id];
    if (!force && cached != null && cached.fresh) return;
    final results = await Future.wait<int?>([
      _count('post_likes', 'post_id', id),
      _count(PcConfig.commentsTable, 'id', id),
    ]);
    if (_isDisposed) return;
    final likes = results[0];
    final comments = results[1];
    if (likes == null && comments == null) return;
    var l = _likeBusy ? state.likesCount : (likes ?? state.likesCount);
    if (state.isLiked && l < 1) l = 1;
    final cm = comments ?? state.commentsCount;
    if (l != state.likesCount || cm != state.commentsCount) {
      state = state.copyWith(likesCount: l, commentsCount: cm);
    }
    PcCache.instance.setCounts(id, l, cm);
    PcCache.instance.optimisticLikeCounts[id] = l;
  }

  Future<void> _verifyLikeStatusFromServer(String postId) async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final res = await Supabase.instance.client
          .from('post_likes')
          .select('post_id')
          .eq('post_id', postId)
          .eq('user_id', uid)
          .maybeSingle()
          .timeout(PcConfig.likeVerifyTimeout);
      if (_isDisposed || _likeBusy) return;
      final reallyLiked = res != null;
      if (reallyLiked != state.isLiked) {
        var n = state.likesCount;
        if (reallyLiked && n < 1) n = 1;
        state = state.copyWith(isLiked: reallyLiked, likesCount: n);
      } else if (reallyLiked && state.likesCount < 1) {
        state = state.copyWith(likesCount: 1);
      }
      PcCache.instance.optimisticLikes[postId] = reallyLiked;
      PcCache.instance.optimisticLikeCounts[postId] = state.likesCount;
      if (reallyLiked && !PcCache.instance.myReactions.containsKey(postId)) {
        try {
          final r = await Supabase.instance.client
              .from('post_reactions')
              .select('reaction')
              .eq('post_id', postId)
              .eq('user_id', uid)
              .maybeSingle()
              .timeout(PcConfig.likeVerifyTimeout);
          final code = r?['reaction']?.toString();
          if (code != null && pcReactionEmoji(code) != null && !_isDisposed) {
            PcCache.instance.myReactions[postId] = code;
            state = state.copyWith(isLiked: true);
          }
        } catch (_) {}
      }
    } catch (e) {
      PcLog.warn('verifyLikeStatus failed', {'postId': postId, 'error': '$e'});
    }
  }

  Future<void> toggleLike() async {
    if (_likeBusy || !_isAuthenticated || _isDisposed) return;
    _likeBusy = true;
    final id = state.id;
    final wasLiked = state.isLiked;
    final oldCount = state.likesCount;
    final newLiked = !wasLiked;
    final newCount =
        wasLiked ? (oldCount - 1).clamp(0, 1 << 30) : oldCount + 1;
    state = state.copyWith(isLiked: newLiked, likesCount: newCount);
    PcCache.instance.optimisticLikes[id] = newLiked;
    PcCache.instance.optimisticLikeCounts[id] = newCount;
    PcCache.instance.setCounts(id, newCount, state.commentsCount);
    if (wasLiked) {
      PcCache.instance.myReactions.remove(id);
      _deleteReaction(id);
    }
    var failed = false;
    try {
      final service = ref.read(networkServiceProvider);
      try {
        final result =
            await service.togglePostLike(id).timeout(PcConfig.networkTimeout);
        if (_isDisposed) return;
        state = state.copyWith(isLiked: result.liked);
        PcCache.instance.optimisticLikes[id] = result.liked;
      } catch (_) {
        if (_isDisposed) return;
        if (wasLiked) {
          await service.unlikePost(id).timeout(PcConfig.networkTimeout);
        } else {
          await service.likePost(id).timeout(PcConfig.networkTimeout);
        }
      }
    } catch (e) {
      failed = true;
      PcLog.error('toggleLike failed', {'postId': id});
      if (!_isDisposed) {
        state = state.copyWith(isLiked: wasLiked, likesCount: oldCount);
        PcCache.instance.optimisticLikes[id] = wasLiked;
        PcCache.instance.optimisticLikeCounts[id] = oldCount;
        PcCache.instance.setCounts(id, oldCount, state.commentsCount);
      }
    } finally {
      if (!_isDisposed) _likeBusy = false;
    }
    if (!_isDisposed && !failed) await refreshCounts(force: true);
  }

  Future<void> react(String code) async {
    if (!_isAuthenticated || _isDisposed || pcReactionEmoji(code) == null) return;
    final id = state.id;
    PcCache.instance.myReactions[id] = code;
    if (!state.isLiked) await toggleLike();
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;
    try {
      await Supabase.instance.client.from('post_reactions').upsert(
          {'post_id': id, 'user_id': uid, 'reaction': code},
          onConflict: 'post_id,user_id').timeout(PcConfig.networkTimeout);
    } catch (e) {
      PcLog.warn('react save failed (table post_reactions ?)', {'error': '$e'});
    }
  }

  Future<void> _deleteReaction(String postId) async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;
    try {
      await Supabase.instance.client
          .from('post_reactions')
          .delete()
          .eq('post_id', postId)
          .eq('user_id', uid)
          .timeout(PcConfig.networkTimeout);
    } catch (_) {}
  }

  Future<void> toggleSave() async {
    if (!_isAuthenticated || _isDisposed) return;
    final was = state.isSaved;
    final newSaved = !was;
    state = state.copyWith(isSaved: newSaved);
    PcCache.instance.optimisticSaves[state.id] = newSaved;
    try {
      final service = ref.read(networkServiceProvider);
      if (was) {
        await service.unsavePost(state.id).timeout(PcConfig.networkTimeout);
      } else {
        await service.savePost(state.id).timeout(PcConfig.networkTimeout);
      }
    } catch (e) {
      PcLog.error('toggleSave failed', {'postId': state.id});
      if (!_isDisposed) {
        state = state.copyWith(isSaved: was);
        PcCache.instance.optimisticSaves[state.id] = was;
      }
    }
  }

  void updateContent(String content) {
    if (!_isDisposed) {
      state = state.copyWith(content: PcValidators.sanitize(content));
    }
  }

  // ✅ NOUVEAU : édition des médias (copyWith(mediaUrls) → nouvel objet,
  // le cache lazy imageUrls/videoUrls est reconstruit proprement).
  void updateMedia(List<String> mediaUrls) {
    if (!_isDisposed) {
      state = state.copyWith(
        mediaUrls: List<String>.from(mediaUrls),
        updatedAt: DateTime.now(),
      );
    }
  }

  void incrementRepost() {
    if (_isDisposed) return;
    final n = state.repostsCount + 1;
    state = state.copyWith(repostsCount: n, isReposted: true);
    PcCache.instance.optimisticReposts[state.id] = true;
    PcCache.instance.optimisticRepostCounts[state.id] = n;
  }
}

// ============================================================================
// ANIMATION « POP »
// ============================================================================
class PcPop extends StatefulWidget {
  final bool active;
  final Widget child;
  const PcPop({super.key, required this.active, required this.child});
  @override
  State<PcPop> createState() => _PcPopState();
}

class _PcPopState extends State<PcPop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 340));
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.4)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 40),
    TweenSequenceItem(
        tween: Tween(begin: 1.4, end: 1.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 60),
  ]).animate(_c);

  @override
  void didUpdateWidget(covariant PcPop old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _scale, child: widget.child);
}

// ============================================================================
// ✅ BURST DOUBLE-TAP (scale élastique + fade in/out, 700 ms)
// ============================================================================
class PcBurst extends StatefulWidget {
  final Widget child;
  const PcBurst({super.key, required this.child});
  @override
  State<PcBurst> createState() => _PcBurstState();
}

class _PcBurstState extends State<PcBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700));
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
        tween: Tween(begin: 0.3, end: 1.15)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 45),
    TweenSequenceItem(
        tween: Tween(begin: 1.15, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 20),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 35),
  ]).animate(_c);
  late final Animation<double> _opacity = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 18),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 57),
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 25),
  ]).animate(_c);

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _opacity,
        child: ScaleTransition(scale: _scale, child: widget.child),
      );
}

// ============================================================================
// COMPTEUR ANIMÉ
// ============================================================================
class PcAnimatedCount extends StatelessWidget {
  final int count;
  final Color color;
  final double fontSize;
  const PcAnimatedCount({
    super.key,
    required this.count,
    required this.color,
    this.fontSize = 11,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      transitionBuilder: (child, anim) => ScaleTransition(
        scale: anim,
        child: FadeTransition(opacity: anim, child: child),
      ),
      child: Text(
        pcCount(count),
        key: ValueKey<int>(count),
        style: ThixPolicy.labelStyle.copyWith(
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

// ============================================================================
// IMAGE ADAPTATIVE
// ============================================================================
class PcAdaptiveImage extends StatefulWidget {
  final String url;
  final int cacheWidth;
  final VoidCallback? onTap;
  const PcAdaptiveImage(
      {super.key, required this.url, required this.cacheWidth, this.onTap});
  @override
  State<PcAdaptiveImage> createState() => _PcAdaptiveImageState();
}

class _PcAdaptiveImageState extends State<PcAdaptiveImage> {
  late CachedNetworkImageProvider _provider;
  ImageStream? _stream;
  ImageStreamListener? _listener;
  double? _ratio;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _ratio = PcCache.instance.getImageRatio(widget.url);
    _resolve();
  }

  @override
  void didUpdateWidget(covariant PcAdaptiveImage old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) {
      _detach();
      _ratio = PcCache.instance.getImageRatio(widget.url);
      _error = false;
      _resolve();
    }
  }

  void _resolve() {
    _provider =
        CachedNetworkImageProvider(widget.url, maxWidth: widget.cacheWidth);
    final stream = _provider.resolve(ImageConfiguration.empty);
    _listener = ImageStreamListener(
      (info, _) {
        final w = info.image.width;
        final h = info.image.height;
        if (w <= 0 || h <= 0) return;
        final r = w / h;
        PcCache.instance.setImageRatio(widget.url, r);
        if (mounted && (_ratio == null || (r - _ratio!).abs() > 0.01)) {
          setState(() => _ratio = r);
        }
      },
      onError: (_, __) {
        if (mounted) setState(() => _error = true);
      },
    );
    stream.addListener(_listener!);
    _stream = stream;
  }

  void _detach() {
    if (_stream != null && _listener != null) {
      _stream!.removeListener(_listener!);
    }
    _stream = null;
    _listener = null;
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final soft = PcTheme.soft(context);
    if (_error) {
      return AspectRatio(
        aspectRatio: 1,
        child: Container(
            color: soft,
            child: Icon(Icons.broken_image_outlined,
                color: PcTheme.text2(context))),
      );
    }
    final ratio = (_ratio ?? 1.0)
        .clamp(PcConfig.minImageRatio, PcConfig.maxImageRatio)
        .toDouble();
    return GestureDetector(
      onTap: widget.onTap,
      child: AspectRatio(
        aspectRatio: ratio,
        child: Image(
          image: _provider,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
          frameBuilder: (ctx, child, frame, sync) {
            if (sync) return child;
            return Stack(fit: StackFit.expand, children: [
              Container(color: soft),
              AnimatedOpacity(
                opacity: frame == null ? 0 : 1,
                duration: const Duration(milliseconds: 160),
                child: child,
              ),
              if (frame == null)
                Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: PcTheme.text(ctx)),
                  ),
                ),
            ]);
          },
        ),
      ),
    );
  }
}

// ============================================================================
// POST ORIGINAL (embed d'un repost)
// ============================================================================
class PcOriginalPostEmbed extends ConsumerWidget {
  final String postId;
  const PcOriginalPostEmbed({super.key, required this.postId});

  BoxDecoration _box(BuildContext c) => BoxDecoration(
        color: PcTheme.soft(c),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PcTheme.line(c)),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_originalPostProvider(postId));
    return async.when(
      loading: () => Container(
        height: 80,
        decoration: _box(context),
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: PcTheme.text(context)),
          ),
        ),
      ),
      error: (_, __) => _unavailable(context),
      data: (o) => o == null ? _unavailable(context) : _card(context, o),
    );
  }

  Widget _unavailable(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: _box(context),
      child: Row(children: [
        Icon(Icons.info_outline_rounded, color: PcTheme.text2(context), size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            pcTr(l10n, 'post_original_unavailable', "Ce post n'est plus disponible"),
            style: ThixPolicy.captionStyle.copyWith(color: PcTheme.text2(context)),
          ),
        ),
      ]),
    );
  }

  Widget _card(BuildContext context, NetworkPost original) {
    final name = PcValidators.sanitizeLine(original.authorName, maxLength: 100);
    final avatar = pcSafeImageUrl(original.authorAvatar);
    final content =
        PcValidators.sanitize(pcPlainText(original.content), maxLength: 600);
    final media = <String>[
      ...original.imageUrls.where(PcValidators.isValidUrl),
      ...original.videoUrls.where(PcValidators.isValidUrl),
    ];
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (!PcValidators.isValidId(original.id)) return;
        HapticFeedback.selectionClick();
        context.push('/network/comments/${original.id}');
      },
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: _box(context),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            GestureDetector(
              onTap: () {
                if (!PcValidators.isValidId(original.userId)) return;
                HapticFeedback.selectionClick();
                context.push('/network/profile/${original.userId}');
              },
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                    shape: BoxShape.circle, color: PcTheme.soft(context)),
                child: ClipOval(
                  child: avatar != null
                      ? CachedNetworkImage(
                          imageUrl: avatar, fit: BoxFit.cover, memCacheWidth: 120)
                      : Icon(Icons.person_rounded,
                          size: 14, color: PcTheme.text2(context)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  name.isEmpty ? 'Utilisateur' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ThixPolicy.titleStyle.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: PcTheme.text(context)),
                ),
                Text(
                  pcTimeAgo(context, original.createdAt),
                  style: ThixPolicy.captionStyle
                      .copyWith(fontSize: 10, color: PcTheme.text2(context)),
                ),
              ]),
            ),
          ]),
          if (content.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              content,
              maxLines: 5,
              overflow: TextOverflow.ellipsis,
              style: ThixPolicy.bodyStyle.copyWith(
                  fontSize: 13, height: 1.4, color: PcTheme.text(context)),
            ),
          ],
          if (media.isNotEmpty) ...[
            const SizedBox(height: 8),
            _media(context, media),
          ],
        ]),
      ),
    );
  }

  Widget _media(BuildContext context, List<String> urls) {
    final first = urls.first;
    final imageOnly = urls.where((u) => !pcIsVideoUrl(u)).toList();
    final extra = urls.length - 1;
    Widget tile;
    if (pcIsVideoUrl(first)) {
      tile = PcVideoThumbTile(
        videoUrl: first,
        onTap: () {
          HapticFeedback.mediumImpact();
          Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => PcFullScreenVideoPlayer(videoUrl: first)));
        },
      );
    } else {
      tile = GestureDetector(
        onTap: () {
          HapticFeedback.mediumImpact();
          Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => PcFullScreenGallery(
              imageUrls: imageOnly,
              initialIndex:
                  imageOnly.indexOf(first).clamp(0, imageOnly.length - 1),
            ),
          ));
        },
        child: CachedNetworkImage(
          imageUrl: first,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          memCacheWidth: pcCacheWidth(context),
          placeholder: (_, __) => Container(color: PcTheme.soft(context)),
          errorWidget: (_, __, ___) => Container(
            color: PcTheme.soft(context),
            child: Icon(Icons.broken_image_outlined, color: PcTheme.text2(context)),
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 170,
        width: double.infinity,
        child: Stack(fit: StackFit.expand, children: [
          tile,
          if (extra > 0)
            Positioned(
              right: 8,
              bottom: 8,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(10)),
                child: Text('+$extra',
                    style: ThixPolicy.captionStyle.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12)),
              ),
            ),
        ]),
      ),
    );
  }
}

// ============================================================================
// BOUTON ROND SUR LES MÉDIAS
// ============================================================================
class PcMediaChipButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String semanticsLabel;
  const PcMediaChipButton(
      {super.key,
      required this.icon,
      required this.onTap,
      required this.semanticsLabel});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.5),
            shape: BoxShape.circle,
            border:
                Border.all(color: Colors.white.withValues(alpha: 0.35)),
          ),
          child: Icon(icon, size: 14, color: Colors.white),
        ),
      ),
    );
  }
}

// ============================================================================
// GALERIE PLEIN ÉCRAN
// ============================================================================
class PcFullScreenGallery extends StatefulWidget {
  final List<String> imageUrls;
  final int initialIndex;
  const PcFullScreenGallery(
      {super.key, required this.imageUrls, required this.initialIndex});
  @override
  State<PcFullScreenGallery> createState() => _PcFullScreenGalleryState();
}

class _PcFullScreenGalleryState extends State<PcFullScreenGallery> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.imageUrls.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, widget.imageUrls.length - 1);
    _controller = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final total = widget.imageUrls.length;
    final current = total == 0 ? null : widget.imageUrls[_index];
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: total > 1
            ? Text('${_index + 1} / $total',
                style: const TextStyle(color: Colors.white, fontSize: 14))
            : null,
        actions: [
          if (current != null) ...[
            IconButton(
              tooltip: pcTr(l10n, 'post_copy_link', 'Copier le lien'),
              icon: const Icon(Icons.link_rounded),
              onPressed: () => pcCopy(
                  context, current, pcTr(l10n, 'post_link_copied', 'Lien copié')),
            ),
            IconButton(
              tooltip:
                  pcTr(l10n, 'post_download_photo', 'Télécharger la photo'),
              icon: const Icon(Icons.download_rounded),
              onPressed: () => pcDownloadMedia(context, current),
            ),
          ],
        ],
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: total,
        onPageChanged: (i) => setState(() => _index = i),
        itemBuilder: (_, index) => InteractiveViewer(
          minScale: 1,
          maxScale: 5,
          child: Center(
            child: CachedNetworkImage(
              imageUrl: widget.imageUrls[index],
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              fadeInDuration: const Duration(milliseconds: 120),
              placeholder: (_, __) => const Center(
                  child: CircularProgressIndicator(color: Colors.white)),
              errorWidget: (_, __, ___) => const Icon(
                  Icons.broken_image_outlined,
                  color: Colors.white54,
                  size: 48),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// LECTEUR VIDÉO PLEIN ÉCRAN
// ============================================================================
class PcFullScreenVideoPlayer extends StatefulWidget {
  final String videoUrl;
  const PcFullScreenVideoPlayer({super.key, required this.videoUrl});
  @override
  State<PcFullScreenVideoPlayer> createState() => _PcFullScreenVideoPlayerState();
}

class _PcFullScreenVideoPlayerState extends State<PcFullScreenVideoPlayer> {
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _hasError = false;
  bool _showControls = true;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final uri = Uri.tryParse(widget.videoUrl);
    if (uri == null || !PcValidators.isValidUrl(widget.videoUrl)) {
      setState(() => _hasError = true);
      return;
    }
    final c = VideoPlayerController.networkUrl(uri,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: false));
    _controller = c;
    try {
      await c.initialize();
      if (!mounted) return;
      await c.setLooping(false);
      await c.play();
      if (!mounted) return;
      setState(() => _initialized = true);
      _scheduleHide();
    } catch (e) {
      PcLog.error('video init failed', {'error': '$e'});
      if (mounted) setState(() => _hasError = true);
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && (_controller?.value.isPlaying ?? false)) {
        setState(() => _showControls = false);
      }
    });
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) _scheduleHide();
  }

  Future<void> _togglePlay() async {
    final c = _controller;
    if (c == null || !_initialized) return;
    HapticFeedback.selectionClick();
    final v = c.value;
    final ended = v.duration > Duration.zero && v.position >= v.duration;
    if (v.isPlaying) {
      await c.pause();
      _hideTimer?.cancel();
    } else {
      if (ended) await c.seekTo(Duration.zero);
      await c.play();
      _scheduleHide();
    }
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            tooltip:
                pcTr(l10n, 'post_download_video', 'Télécharger la vidéo'),
            icon: const Icon(Icons.download_rounded),
            onPressed: () => pcDownloadMedia(context, widget.videoUrl),
          ),
        ],
      ),
      body: _body(l10n),
    );
  }

  Widget _body(AppLocalizations l10n) {
    if (_hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline_rounded,
                color: Colors.white70, size: 40),
            const SizedBox(height: 12),
            Text(
                pcTr(l10n, 'post_video_error', 'Impossible de lire cette vidéo'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 14)),
          ]),
        ),
      );
    }
    final c = _controller;
    if (!_initialized || c == null) {
      return const Center(child: CircularProgressIndicator(color: Colors.white));
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggleControls,
      child: Stack(fit: StackFit.expand, children: [
        Center(
          child: AspectRatio(
            aspectRatio:
                c.value.aspectRatio == 0 ? 16 / 9 : c.value.aspectRatio,
            child: VideoPlayer(c),
          ),
        ),
        ValueListenableBuilder<VideoPlayerValue>(
          valueListenable: c,
          builder: (context, value, _) {
            final ended =
                value.duration > Duration.zero && value.position >= value.duration;
            final showCenter = _showControls || !value.isPlaying;
            return Stack(fit: StackFit.expand, children: [
              if (value.isBuffering)
                const Center(
                    child: CircularProgressIndicator(color: Colors.white)),
              if (showCenter && !value.isBuffering)
                Center(
                  child: GestureDetector(
                    onTap: _togglePlay,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          shape: BoxShape.circle),
                      child: Icon(
                        ended
                            ? Icons.replay_rounded
                            : (value.isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded),
                        color: Colors.white,
                        size: 44,
                      ),
                    ),
                  ),
                ),
              if (_showControls)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 24,
                  child: SafeArea(
                    top: false,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      VideoProgressIndicator(
                        c,
                        allowScrubbing: true,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        colors: const VideoProgressColors(
                          playedColor: Colors.white,
                          bufferedColor: Colors.white38,
                          backgroundColor: Colors.white24,
                        ),
                      ),
                      Row(children: [
                        Text(_fmt(value.position),
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12)),
                        const Spacer(),
                        Text(_fmt(value.duration),
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12)),
                      ]),
                    ]),
                  ),
                ),
            ]);
          },
        ),
      ]),
    );
  }
}

// ============================================================================
// BADGES PREMIUM
// ============================================================================
class PcBadgeStyle {
  final Color color;
  final IconData icon;
  final bool pulse;
  const PcBadgeStyle(this.color, this.icon, {this.pulse = false});
}

class PcStaticBadgeChip extends StatelessWidget {
  final PcBadgeStyle style;
  final String label;
  const PcStaticBadgeChip(
      {super.key, required this.style, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: style.color,
        borderRadius: BorderRadius.circular(PcConfig.rPill),
        boxShadow: [
          BoxShadow(
              color: style.color.withValues(alpha: 0.35),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(style.icon, size: 13, color: Colors.white),
        const SizedBox(width: 6),
        Text(label,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 11.5,
                letterSpacing: 0.7,
                height: 1)),
      ]),
    );
  }
}

class PcPulsingBadge extends StatefulWidget {
  final PcBadgeStyle style;
  final String label;
  const PcPulsingBadge(
      {super.key, required this.style, required this.label});
  @override
  State<PcPulsingBadge> createState() => _PcPulsingBadgeState();
}

class _PcPulsingBadgeState extends State<PcPulsingBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 950));
    _scale = Tween<double>(begin: 1.0, end: 1.06)
        .chain(CurveTween(curve: Curves.easeInOut))
        .animate(_ctrl);
    _glow = Tween<double>(begin: 0.25, end: 0.6)
        .chain(CurveTween(curve: Curves.easeInOut))
        .animate(_ctrl);
    _ctrl.repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: widget.style.color,
          borderRadius: BorderRadius.circular(PcConfig.rPill),
          boxShadow: [
            BoxShadow(
              color: widget.style.color.withValues(alpha: _glow.value),
              blurRadius: 12,
              spreadRadius: 1,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Transform.scale(
          scale: _scale.value,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(widget.style.icon, size: 13, color: Colors.white),
            const SizedBox(width: 6),
            Text(widget.label,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 11.5,
                    letterSpacing: 0.7,
                    height: 1)),
          ]),
        ),
      ),
    );
  }
}

// ============================================================================
// ✅ BOUTON D'ACTION — pill home + micro-press scale
// ============================================================================
class PcActionBtn extends StatefulWidget {
  const PcActionBtn({
    super.key,
    required this.icon,
    this.label = '',
    required this.color,
    required this.onTap,
    this.onLongPress,
    this.iconWidget,
    this.semanticsLabel,
    this.labelWidget,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Widget? iconWidget;
  final String? semanticsLabel;
  final Widget? labelWidget;

  @override
  State<PcActionBtn> createState() => _PcActionBtnState();
}

class _PcActionBtnState extends State<PcActionBtn> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        label: widget.semanticsLabel ?? widget.label,
        child: GestureDetector(
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          onTapDown: (_) => setState(() => _down = true),
          onTapUp: (_) => setState(() => _down = false),
          onTapCancel: () => setState(() => _down = false),
          behavior: HitTestBehavior.opaque,
          child: AnimatedScale(
            scale: _down ? 0.93 : 1.0,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding:
                  const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
              decoration: BoxDecoration(
                color: PcTheme.soft(context),
                borderRadius: BorderRadius.circular(PcConfig.rPill),
              ),
              child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    widget.iconWidget ??
                        Icon(widget.icon, size: 17, color: widget.color),
                    const SizedBox(width: 5),
                    Flexible(
                      child: (widget.labelWidget != null)
                          ? DefaultTextStyle.merge(
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                              child: widget.labelWidget!,
                            )
                          : Text(
                              widget.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ThixPolicy.labelStyle.copyWith(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: widget.color),
                            ),
                    ),
                  ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Petit emoji rond pour la pile de réactions.
class PcReactionDot extends StatelessWidget {
  final Color bg;
  final String emoji;
  final double left;
  const PcReactionDot({
    super.key,
    required this.bg,
    required this.emoji,
    required this.left,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      child: Container(
        width: 19,
        height: 19,
        decoration: BoxDecoration(
          color: bg,
          shape: BoxShape.circle,
          border: Border.all(color: PcTheme.card(context), width: 1.6),
        ),
        alignment: Alignment.center,
        child: Text(emoji, style: const TextStyle(fontSize: 9.5, height: 1)),
      ),
    );
  }
}

// ============================================================================
// AUDIO (compact, encre neutre)
// ============================================================================
class PcAudioPlayer extends StatefulWidget {
  final String audioUrl;
  final int? duration;
  const PcAudioPlayer({super.key, required this.audioUrl, this.duration});
  @override
  State<PcAudioPlayer> createState() => _PcAudioPlayerState();
}

class _PcAudioPlayerState extends State<PcAudioPlayer> {
  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  double _speed = 1.0;
  bool _valid = false;
  StreamSubscription<PlayerState>? _s1;
  StreamSubscription<Duration>? _s2;
  StreamSubscription<Duration>? _s3;

  @override
  void initState() {
    super.initState();
    _valid = PcValidators.isValidUrl(widget.audioUrl);
    if (_valid) {
      _player.setSourceUrl(widget.audioUrl);
      _s1 = _player.onPlayerStateChanged.listen((s) {
        if (mounted) setState(() => _isPlaying = s == PlayerState.playing);
      });
      _s2 = _player.onDurationChanged.listen((d) {
        if (mounted) setState(() => _duration = d);
      });
      _s3 = _player.onPositionChanged.listen((p) {
        if (mounted) setState(() => _position = p);
      });
    }
  }

  @override
  void dispose() {
    _s1?.cancel();
    _s2?.cancel();
    _s3?.cancel();
    _player.dispose();
    super.dispose();
  }

  void _cycleSpeed() {
    setState(() {
      _speed = _speed == 1.0 ? 1.5 : (_speed == 1.5 ? 2.0 : 1.0);
      _player.setPlaybackRate(_speed);
    });
    HapticFeedback.selectionClick();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    if (!_valid) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final progress = _duration.inMilliseconds > 0
        ? _position.inMilliseconds / _duration.inMilliseconds
        : 0.0;
    final remaining = _duration - _position;
    final t2 = PcTheme.text2(context);
    final ink = PcTheme.text(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: PcTheme.soft(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PcTheme.line(context)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: ink, shape: BoxShape.circle),
            child: Icon(Icons.graphic_eq_rounded,
                color: PcTheme.onText(context), size: 15),
          ),
          const SizedBox(width: 8),
          Text(pcTr(l10n, 'post_voice_note', 'Note vocale'),
              style: ThixPolicy.labelStyle.copyWith(
                  fontWeight: FontWeight.bold,
                  color: PcTheme.text(context),
                  fontSize: 11.5)),
          const Spacer(),
          if (_duration.inSeconds > 0)
            Text(_fmt(_duration),
                style: ThixPolicy.captionStyle
                    .copyWith(color: t2, fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          GestureDetector(
            onTap: () {
              if (_isPlaying) {
                _player.pause();
              } else {
                _player.play(UrlSource(widget.audioUrl));
              }
              HapticFeedback.lightImpact();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: ink,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 8,
                      offset: const Offset(0, 2))
                ],
              ),
              child: Icon(
                  _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: PcTheme.onText(context),
                  size: 21),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: LayoutBuilder(
              builder: (context, cons) => GestureDetector(
                onTapDown: (d) {
                  final p = d.localPosition.dx / cons.maxWidth;
                  if (p >= 0 && p <= 1 && _duration.inMilliseconds > 0) {
                    _player.seek(Duration(
                        milliseconds:
                            (_duration.inMilliseconds * p).round()));
                  }
                },
                child: CustomPaint(
                  size: const Size(double.infinity, 26),
                  painter: _WaveformPainter(progress: progress, color: ink),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _cycleSpeed,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: PcTheme.card(context),
                borderRadius: BorderRadius.circular(PcConfig.rPill),
                border: Border.all(color: PcTheme.line(context)),
              ),
              child: Text('${_speed}x',
                  style: ThixPolicy.captionStyle.copyWith(
                      color: ink, fontWeight: FontWeight.bold, fontSize: 10.5)),
            ),
          ),
        ]),
        const SizedBox(height: 6),
        Row(children: [
          Text(_fmt(_position),
              style:
                  ThixPolicy.captionStyle.copyWith(color: t2, fontSize: 9.5)),
          const Spacer(),
          Text('-${_fmt(remaining.isNegative ? Duration.zero : remaining)}',
              style:
                  ThixPolicy.captionStyle.copyWith(color: t2, fontSize: 9.5)),
        ]),
      ]),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final double progress;
  final Color color;
  _WaveformPainter({required this.progress, required this.color});
  static const int _bars = 40;

  @override
  void paint(Canvas canvas, Size size) {
    final bw = size.width / (_bars * 1.5);
    final sp = bw * 0.5;
    final on = Paint()..color = color;
    final off = Paint()..color = color.withValues(alpha: 0.3);
    for (var i = 0; i < _bars; i++) {
      final x = i * (bw + sp);
      final hp = (sin(i * 0.5) * 0.3 + 0.5 + (i % 3) * 0.1).clamp(0.2, 0.9);
      final bh = size.height * hp;
      final y = (size.height - bh) / 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, bw, bh), Radius.circular(bw / 2)),
        (i / _bars) <= progress ? on : off,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter old) =>
      old.progress != progress || old.color != color;
}

// ============================================================================
// APERÇU DE LIEN
// ============================================================================
class PcLinkPreview extends StatefulWidget {
  final String url;
  final bool hasMedia;
  const PcLinkPreview({super.key, required this.url, this.hasMedia = false});
  @override
  State<PcLinkPreview> createState() => _PcLinkPreviewState();
}

class _PcLinkPreviewState extends State<PcLinkPreview> {
  Map<String, dynamic>? _data;

  String get _domain =>
      Uri.tryParse(widget.url)?.host.replaceFirst('www.', '') ?? '';

  String get _favicon {
    final host = Uri.tryParse(widget.url)?.host ?? '';
    return 'https://www.google.com/s2/favicons?domain=$host&sz=${PcConfig.avatarFallbackSize}';
  }

  String? get _ytId {
    final u = Uri.tryParse(widget.url);
    if (u == null) return null;
    final host = u.host
        .toLowerCase()
        .replaceFirst('www.', '')
        .replaceFirst('m.', '');
    String? id;
    if (host == 'youtu.be') {
      id = u.pathSegments.isNotEmpty ? u.pathSegments.first : null;
    } else if (host == 'youtube.com' || host == 'music.youtube.com') {
      id = u.queryParameters['v'];
      if (id == null &&
          u.pathSegments.length >= 2 &&
          const ['shorts', 'embed', 'live'].contains(u.pathSegments[0])) {
        id = u.pathSegments[1];
      }
    }
    if (id != null && RegExp(r'^[A-Za-z0-9_-]{6,15}$').hasMatch(id)) return id;
    return null;
  }

  String? get _ytThumb =>
      _ytId == null ? null : 'https://i.ytimg.com/vi/$_ytId/hqdefault.jpg';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!PcValidators.isSafeExternalFetchUrl(widget.url)) return;
    final cached = PcCache.instance.getLinkPreview(widget.url);
    if (cached != null) {
      _data = cached;
      return;
    }
    try {
      final r = await Supabase.instance.client.functions
          .invoke('link-preview', body: <String, dynamic>{'url': widget.url})
          .timeout(PcConfig.linkPreviewTimeout);
      if (r.data is Map) {
        final d = Map<String, dynamic>.from(r.data as Map);
        PcCache.instance.setLinkPreview(widget.url, d);
        if (mounted) setState(() => _data = d);
      }
    } catch (_) {
      PcLog.warn('LinkPreview fetch failed');
    }
  }

  Future<void> _open() async {
    final uri = Uri.parse(widget.url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  BoxDecoration _deco(BuildContext c) => BoxDecoration(
        color: PcTheme.soft(c),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PcTheme.line(c)),
      );

  Widget _faviconBox(BuildContext c) => Container(
        color: PcTheme.soft(c),
        alignment: Alignment.center,
        child: CachedNetworkImage(
          imageUrl: _favicon,
          width: 28,
          height: 28,
          fit: BoxFit.contain,
          errorWidget: (_, __, ___) =>
              Icon(Icons.link_rounded, color: PcTheme.text(c), size: 22),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (_domain.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    var title = PcValidators.sanitizeLine(_data?['title']?.toString() ?? '',
        maxLength: 300);
    final desc = PcValidators.sanitizeLine(
        _data?['description']?.toString() ?? '',
        maxLength: 500);
    final og = pcSafeImageUrl(_data?['image']?.toString());
    final yt = _ytThumb;
    if (title.isEmpty) title = yt != null ? 'YouTube' : _domain;
    return GestureDetector(
      onTap: _open,
      onLongPress: () => pcCopy(
          context, widget.url, pcTr(l10n, 'post_link_copied', 'Lien copié')),
      child: (yt != null && !widget.hasMedia)
          ? _big(context, title, og ?? yt)
          : _compact(context, title, desc,
              widget.hasMedia ? null : (og ?? yt)),
    );
  }

  Widget _domainRow(BuildContext c) => Row(children: [
        Icon(Icons.link_rounded, size: 12, color: PcTheme.text2(c)),
        const SizedBox(width: 5),
        Expanded(
          child: Text(_domain,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ThixPolicy.captionStyle.copyWith(
                  color: PcTheme.text2(c),
                  fontSize: 11,
                  fontWeight: FontWeight.w600)),
        ),
      ]);

  Widget _big(BuildContext c, String title, String image) {
    return Container(
      decoration: _deco(c),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(
          aspectRatio: 16 / 9,
          child: Stack(fit: StackFit.expand, children: [
            CachedNetworkImage(
              imageUrl: image,
              fit: BoxFit.cover,
              memCacheWidth: pcCacheWidth(c),
              placeholder: (_, __) => Container(color: PcTheme.soft(c)),
              errorWidget: (_, __, ___) => _faviconBox(c),
            ),
            Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                decoration: BoxDecoration(
                    color: const Color(0xFFE53935),
                    borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.play_arrow_rounded,
                    color: Colors.white, size: 26),
              ),
            ),
          ]),
        ),
        SizedBox(
          height: 60,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ThixPolicy.titleStyle.copyWith(
                          color: PcTheme.text(c),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          height: 1.25)),
                  _domainRow(c),
                ]),
          ),
        ),
      ]),
    );
  }

  Widget _compact(BuildContext c, String title, String desc, String? image) {
    return Container(
      height: 80,
      decoration: _deco(c),
      clipBehavior: Clip.antiAlias,
      child: Row(children: [
        SizedBox(
          width: 80,
          height: 80,
          child: image != null
              ? CachedNetworkImage(
                  imageUrl: image,
                  fit: BoxFit.cover,
                  memCacheWidth: 300,
                  errorWidget: (_, __, ___) => _faviconBox(c))
              : _faviconBox(c),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ThixPolicy.titleStyle.copyWith(
                          color: PcTheme.text(c),
                          fontWeight: FontWeight.bold,
                          fontSize: 12.5,
                          height: 1.25)),
                  if (desc.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(desc,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ThixPolicy.bodySmallStyle.copyWith(
                            color: PcTheme.text2(c), fontSize: 11)),
                  ],
                  const SizedBox(height: 3),
                  _domainRow(c),
                ]),
          ),
        ),
      ]),
    );
  }
}

// ============================================================================
// MINIATURE VIDÉO
// ============================================================================
class PcVideoThumbTile extends StatefulWidget {
  final String videoUrl;
  final double? width;
  final double? height;
  final VoidCallback onTap;
  const PcVideoThumbTile(
      {super.key,
      required this.videoUrl,
      this.width,
      this.height,
      required this.onTap});
  @override
  State<PcVideoThumbTile> createState() => _PcVideoThumbTileState();
}

class _PcVideoThumbTileState extends State<PcVideoThumbTile> {
  static int _activeFrameReaders = 0;
  String? _thumbnailUrl;
  Uint8List? _thumbBytes;
  VideoPlayerController? _frameController;
  bool _frameReady = false;
  bool _countedActive = false;
  bool _loadingThumb = true;
  Duration? _duration;
  Timer? _retryTimer;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    _frameController?.dispose();
    if (_countedActive && _activeFrameReaders > 0) {
      _activeFrameReaders--;
    }
    super.dispose();
  }

  Future<Uint8List?> _nativeThumb() async {
    try {
      return await VideoThumbnail.thumbnailData(
        video: widget.videoUrl,
        imageFormat: ImageFormat.JPEG,
        maxWidth: 640,
        quality: 75,
      ).timeout(const Duration(seconds: 10));
    } catch (e) {
      PcLog.warn('Native thumbnail failed', {'error': '$e'});
      return null;
    }
  }

  Future<String?> _edgeThumb() async {
    try {
      final r = await Supabase.instance.client.functions.invoke(
          'video-thumbnail',
          body: <String, dynamic>{'video_url': widget.videoUrl}).timeout(
          PcConfig.videoThumbTimeout);
      final data = r.data;
      return data is Map
          ? pcSafeImageUrl(data['thumbnail_url']?.toString())
          : null;
    } catch (_) {
      PcLog.warn('Video thumbnail (server) failed');
      return null;
    }
  }

  Future<void> _loadThumbnail() async {
    final cached = PcCache.instance.getVideoThumb(widget.videoUrl);
    if (cached != null) {
      if (mounted) setState(() => _thumbnailUrl = cached);
      if (mounted) setState(() => _loadingThumb = false);
      return;
    }
    if (!PcValidators.isSafeExternalFetchUrl(widget.videoUrl)) {
      if (mounted) setState(() => _loadingThumb = false);
      return;
    }
    if (!kIsWeb) {
      final bytes = await _nativeThumb();
      if (bytes != null && bytes.isNotEmpty && mounted) {
        setState(() {
          _thumbBytes = bytes;
          _loadingThumb = false;
        });
        return;
      }
    }
    final url = await _edgeThumb();
    if (url != null && mounted) {
      PcCache.instance.setVideoThumb(widget.videoUrl, url);
      setState(() {
        _thumbnailUrl = url;
        _loadingThumb = false;
      });
      return;
    }
    await _loadFirstFrame();
    if (mounted) setState(() => _loadingThumb = false);
  }

  Future<void> _loadFirstFrame({int attempt = 0}) async {
    if (!mounted || _frameController != null) return;
    if (_activeFrameReaders >= PcConfig.maxVideoFrameFallbacks) {
      if (attempt < 4) {
        _retryTimer?.cancel();
        _retryTimer = Timer(const Duration(milliseconds: 1200),
            () => _loadFirstFrame(attempt: attempt + 1));
      }
      return;
    }
    final uri = Uri.tryParse(widget.videoUrl);
    if (uri == null || !PcValidators.isValidUrl(widget.videoUrl)) return;
    _activeFrameReaders++;
    _countedActive = true;
    final c = VideoPlayerController.networkUrl(uri,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true));
    _frameController = c;
    try {
      await c.initialize().timeout(const Duration(seconds: 12));
      await c.setVolume(0);
      await c.seekTo(const Duration(milliseconds: 300));
      if (!mounted) return;
      setState(() {
        _frameReady = true;
        _duration = c.value.duration;
      });
    } catch (_) {
      PcLog.warn('Video first frame failed');
      try {
        await c.dispose();
      } catch (_) {}
      if (_frameController == c) _frameController = null;
      if (_countedActive && _activeFrameReaders > 0) {
        _activeFrameReaders--;
        _countedActive = false;
      }
    }
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
  }

  Widget _background() {
    if (_thumbnailUrl != null) {
      return CachedNetworkImage(
        imageUrl: _thumbnailUrl!,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        memCacheWidth: 900,
        errorWidget: (_, __, ___) => _placeholder(),
      );
    }
    if (_thumbBytes != null) {
      return Image.memory(
        _thumbBytes!,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
      );
    }
    final c = _frameController;
    if (_frameReady && c != null && c.value.isInitialized) {
      return FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: c.value.size.width == 0 ? 16 : c.value.size.width,
          height: c.value.size.height == 0 ? 9 : c.value.size.height,
          child: VideoPlayer(c),
        ),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() => Container(
        // ✅ placeholder neutre (plus de violet)
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF101012), Color(0xFF1C1C1E)],
          ),
        ),
        child: Center(
          child: _loadingThumb
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white54))
              : const Icon(Icons.movie_rounded, color: Colors.white38, size: 38),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        width: widget.width,
        height: widget.height,
        color: const Color(0xFF101012),
        child: Stack(fit: StackFit.expand, children: [
          _background(),
          Container(color: Colors.black.withValues(alpha: 0.18)),
          Center(
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                shape: BoxShape.circle,
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.5), width: 1.5),
              ),
              child: const Icon(Icons.play_arrow_rounded,
                  color: Colors.white, size: 30),
            ),
          ),
          Positioned(
            left: 8,
            bottom: 8,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(7)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.videocam_rounded,
                    size: 11, color: Colors.white),
                const SizedBox(width: 4),
                Text(
                  (_duration != null && _duration! > Duration.zero)
                      ? _fmt(_duration!)
                      : pcTr(l10n, 'post_video_badge', 'VIDÉO'),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700),
                ),
              ]),
            ),
          ),
          Positioned(
            top: 6,
            right: 6,
            child: PcMediaChipButton(
              icon: Icons.download_rounded,
              semanticsLabel: pcTr(
                  l10n, 'post_download_video', 'Télécharger la vidéo'),
              onTap: () => pcDownloadMedia(context, widget.videoUrl),
            ),
          ),
        ]),
      ),
    );
  }
}

// ============================================================================
// LIKERS
// ============================================================================
class PcLikersStack extends StatefulWidget {
  final int count;
  final String postId;
  final bool isLikedByMe;
  final AppLocalizations l10n;
  const PcLikersStack(
      {super.key,
      required this.count,
      required this.postId,
      required this.isLikedByMe,
      required this.l10n});
  @override
  State<PcLikersStack> createState() => _PcLikersStackState();
}

class _PcLikersStackState extends State<PcLikersStack> {
  List<String> _avatars = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void didUpdateWidget(covariant PcLikersStack old) {
    super.didUpdateWidget(old);
    if (widget.count != old.count) _fetch(force: true);
  }

  Future<void> _fetch({bool force = false}) async {
    if (widget.count == 0) {
      if (mounted) {
        setState(() {
          _loading = false;
          _avatars = [];
        });
      }
      return;
    }
    final cached = force ? null : PcCache.instance.getLikers(widget.postId);
    if (cached != null) {
      if (mounted) {
        setState(() {
          _avatars = cached;
          _loading = false;
        });
      }
      return;
    }
    try {
      final res = await Supabase.instance.client
          .from('post_likes')
          .select('user_id, profiles(avatar_url)')
          .eq('post_id', widget.postId)
          .order('created_at', ascending: false)
          .limit(PcConfig.maxLikersFetched)
          .timeout(PcConfig.networkTimeout);
      final avatars = <String>[];
      if (res is List) {
        for (final row in res) {
          final p = row['profiles'];
          final url =
              p is Map ? pcSafeImageUrl(p['avatar_url']?.toString()) : null;
          avatars.add(url ?? '');
        }
      }
      PcCache.instance.setLikers(widget.postId, avatars);
      if (mounted) {
        setState(() {
          _avatars = avatars;
          _loading = false;
        });
      }
    } catch (_) {
      PcLog.error('fetchLikersAvatars failed', {'postId': widget.postId});
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = min(PcConfig.maxLikersFetched, widget.count);
    final extra = widget.count - shown;
    // ✅ placeholders neutres (gris home)
    final colors = [
      const Color(0xFF52525B),
      const Color(0xFF6B6B70),
      const Color(0xFF9CA3AF),
      const Color(0xFF71717A),
      const Color(0xFFA1A1AA),
    ];
    final text = widget.isLikedByMe
        ? (widget.count == 1
            ? widget.l10n.t('post_liked_by_you')
            : widget.l10n.t('post_liked_by_you_and_others',
                args: ['${widget.count - 1}']))
        : widget.l10n
            .t('post_liked_by_others', args: ['${widget.count}']);
    final t2 = PcTheme.text2(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(children: [
        Row(
          children: List.generate(shown, (i) {
            final url = _avatars.length > i ? _avatars[i] : '';
            final real = url.isNotEmpty && !_loading;
            return Align(
              widthFactor: 0.7,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors[
                      (widget.postId.hashCode + i).abs() % colors.length],
                  border:
                      Border.all(color: PcTheme.card(context), width: 1.2),
                  image: real
                      ? DecorationImage(
                          image:
                              CachedNetworkImageProvider(url, maxWidth: 80),
                          fit: BoxFit.cover)
                      : null,
                ),
                child: !real
                    ? const Icon(Icons.person, size: 10, color: Colors.white)
                    : null,
              ),
            );
          }),
        ),
        if (extra > 0)
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text('+$extra',
                style: ThixPolicy.captionStyle
                    .copyWith(fontSize: 11, color: t2, fontWeight: FontWeight.bold)),
          ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text,
              style:
                  ThixPolicy.captionStyle.copyWith(fontSize: 11.5, color: t2),
              overflow: TextOverflow.ellipsis),
        ),
      ]),
    );
  }
}

// ============================================================================
// SPACE LIVE — BUS GLOBAL + BANDE ENCRE (point rouge live)
// ============================================================================
class SpaceLiveState {
  final bool active;
  final String title;
  final int listeners;
  final bool muted;
  final bool isHost;
  final String? spaceId;
  const SpaceLiveState({
    this.active = false,
    this.title = '',
    this.listeners = 0,
    this.muted = true,
    this.isHost = false,
    this.spaceId,
  });
}

class SpaceLiveBus extends ChangeNotifier {
  SpaceLiveBus._();
  static final SpaceLiveBus instance = SpaceLiveBus._();
  static VoidCallback? onReopen;
  static VoidCallback? onMuteToggle;
  static VoidCallback? onLeave;

  SpaceLiveState _state = const SpaceLiveState();
  SpaceLiveState get state => _state;

  void update({
    bool? active,
    String? title,
    int? listeners,
    bool? muted,
    bool? isHost,
    String? spaceId,
  }) {
    _state = SpaceLiveState(
      active: active ?? _state.active,
      title: title ?? _state.title,
      listeners: listeners ?? _state.listeners,
      muted: muted ?? _state.muted,
      isHost: isHost ?? _state.isHost,
      spaceId: spaceId ?? _state.spaceId,
    );
    notifyListeners();
  }

  void leave() {
    _state = const SpaceLiveState();
    notifyListeners();
  }
}

class PcSpaceLiveBand extends StatefulWidget {
  final String title;
  final int listeners;
  final bool muted;
  final bool isHost;
  final VoidCallback? onReopen;
  final VoidCallback? onToggleMute;
  final VoidCallback? onLeave;
  const PcSpaceLiveBand({
    super.key,
    required this.title,
    required this.listeners,
    required this.muted,
    required this.isHost,
    this.onReopen,
    this.onToggleMute,
    this.onLeave,
  });
  @override
  State<PcSpaceLiveBand> createState() => _PcSpaceLiveBandState();
}

class _PcSpaceLiveBandState extends State<PcSpaceLiveBand>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = PcTheme.text(context);
    final onInk = PcTheme.onText(context);
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) {
        final dotScale = 1.0 + 0.25 * _pulse.value;
        final micScale = 1.0 + 0.07 * _pulse.value;
        return GestureDetector(
          onTap: widget.onReopen,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: ink, // ✅ bande encre (blanche en dark), charte home
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 12,
                    offset: const Offset(0, 3)),
              ],
            ),
            child: Row(children: [
              Transform.scale(
                scale: micScale,
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: onInk.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: onInk.withValues(alpha: 0.30)),
                  ),
                  child: Icon(
                    widget.muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                    size: 15,
                    color: onInk,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(children: [
                      Transform.scale(
                        scale: dotScale,
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                              color: PcTheme.live, shape: BoxShape.circle),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        widget.isHost
                            ? 'EN SPACE · HÔTE'
                            : 'EN SPACE · AUDITEUR',
                        style: TextStyle(
                          color: onInk.withValues(alpha: 0.7),
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ]),
                    Text(
                      widget.title.isEmpty ? 'Space en cours' : widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: onInk,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: onInk.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.headphones_rounded, size: 12, color: onInk),
                  const SizedBox(width: 4),
                  Text('${widget.listeners}',
                      style: TextStyle(
                          color: onInk,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800)),
                ]),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: widget.onToggleMute,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration:
                      BoxDecoration(color: onInk, shape: BoxShape.circle),
                  child: Icon(
                    widget.muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                    size: 14,
                    color: ink,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: widget.onLeave,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(Icons.close_rounded,
                      size: 17, color: onInk.withValues(alpha: 0.7)),
                ),
              ),
            ]),
          ),
        );
      },
    );
  }
}

/// Compat ascendante uniquement (anciennes réf. externes) — ne plus utiliser.
class Ent {
  Ent._();
  static const Color green = Color(0xFF16A34A);
  static const Color greenDeep = Color(0xFF15803D);
}

class PcSpaceLiveBandHost extends StatelessWidget {
  const PcSpaceLiveBandHost({super.key});
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: SpaceLiveBus.instance,
      builder: (context, _) {
        final s = SpaceLiveBus.instance.state;
        if (!s.active) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
          child: PcSpaceLiveBand(
            title: s.title,
            listeners: s.listeners,
            muted: s.muted,
            isHost: s.isHost,
            onReopen: SpaceLiveBus.onReopen,
            onToggleMute: SpaceLiveBus.onMuteToggle,
            onLeave: SpaceLiveBus.onLeave,
          ),
        );
      },
    );
  }
}
