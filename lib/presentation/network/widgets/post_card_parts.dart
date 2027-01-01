// lib/presentation/network/widgets/post_card_parts.dart
//
// Parties communes de PostCard — THIX HUB (charte Émeraude Glass, compact).
// v5.0 : palette émeraude alignée ThixPolicy, actions labelisées,
// feed bord à bord, logique inchangée (cache, optimistic likes, réactions,
// spaces, vidéo, audio, link preview, galerie, badges).
import 'dart:async';
import 'dart:collection';
import 'dart:math';
import 'dart:typed_data';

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
// PALETTE + THÈME — ÉMERAUDE GLASS (aligné ThixPolicy)
// ============================================================================
class PcMono {
  PcMono._();
  /// ✅ Aligné sur la charte émeraude de la home
  static const Color accent = ThixPolicy.emerald;      // #059669
  static const Color accentDeep = ThixPolicy.emeraldDeep; // #047857
  static const Color accentSoft = ThixPolicy.emeraldSoft; // #10B981
}

class PcTheme {
  PcTheme._();
  static const Color gold = ThixPolicy.emerald;
  static const Color goldDeep = ThixPolicy.emeraldDeep;

  static bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

  static Color card(BuildContext c) =>
      dark(c) ? const Color(0xFF17181C) : Colors.white;

  static Color soft(BuildContext c) =>
      dark(c) ? const Color(0xFF212227) : const Color(0xFFF4F5F7);

  static Color text(BuildContext c) =>
      dark(c) ? const Color(0xFFF5F6F7) : const Color(0xFF0A0A0B);

  static Color text2(BuildContext c) =>
      dark(c) ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);

  static Color line(BuildContext c) => dark(c)
      ? Colors.white.withValues(alpha: 0.08)
      : const Color(0xFFE5E7EB);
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
  static const int cacheMaxSize = 50;
  static const int imageRatioCacheMax = 400;
  static const int maxLikersFetched = 5;
  static const int avatarFallbackSize = 256;
  static const int maxVideoFrameFallbacks = 6;
  static const double cardBottomBorderWidth = 0.0;
  static const double cardFirstTopBorderWidth = 0.0;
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
        .replaceAll(
            RegExp(r'(javascript|data|vbscript):', caseSensitive: false), '')
        .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'), '');
    if (multiline) {
      s = s
          .replaceAll(RegExp(r'[ \t]+\n'), '\n')
          .replaceAll(RegExp(r'\n{3,}'), '\n');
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

void pcToast(BuildContext context, String message,
    {Color? bg, int seconds = 2}) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: bg,
      behavior: SnackBarBehavior.floating,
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
                '${pcTr(l10n, 'post_downloading', 'Téléchargement…')}${v > 0 ? ' ${(v * 100).round()}%' : ''}'),
          ),
        ]),
      ),
    ));

  final result = await MediaSaver.save(url,
      isVideo: isVideo, onProgress: (v) => progress.value = v);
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
    content: Text(msg),
    backgroundColor: ok ? ThixPolicy.success : ThixPolicy.danger,
    behavior: SnackBarBehavior.floating,
    duration: const Duration(seconds: 2),
  ));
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

  final LinkedHashMap<String, _CacheEntry<List<String>>> _likers =
      LinkedHashMap();
  final LinkedHashMap<String, _CacheEntry<Map<String, dynamic>>> _linkPreviews =
      LinkedHashMap();
  final LinkedHashMap<String, _CacheEntry<String>> _videoThumbs =
      LinkedHashMap();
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
  Map<String, dynamic>? getLinkPreview(String url) =>
      _get(_linkPreviews, url);
  void setLinkPreview(String url, Map<String, dynamic> d) =>
      _set(_linkPreviews, url, d);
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
    return Material(
      color: PcTheme.card(context),
      elevation: 10,
      shadowColor: Colors.black38,
      borderRadius: BorderRadius.circular(28),
      child: Padding(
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
                    child: Text(r.value,
                        style: const TextStyle(fontSize: 26))),
              ),
            ),
        ]),
      ),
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
    PcLog.warn('original post load failed',
        {'postId': postId, 'error': '$e'});
    return null;
  }
});

// ============================================================================
// STATE NOTIFIER — compteurs réels + like optimiste
// ============================================================================
final postItemProvider =
    StateNotifierProvider.autoDispose<PostItemNotifier, NetworkPost>(
  (ref) => throw UnimplementedError(
      'postItemProvider doit être surchargé par PostCard'),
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
      PcLog.warn('verifyLikeStatus failed',
          {'postId': postId, 'error': '$e'});
    }
  }

  Future<void> toggleLike() async {
    if (_likeBusy || !_isAuthenticated || _isDisposed) return;
    _likeBusy = true;
    final id = state.id;
    final wasLiked = state.isLiked;
    final oldCount = state.likesCount;
    final newLiked = !wasLiked;
    final newCount = wasLiked ? (oldCount - 1).clamp(0, 1 << 30) : oldCount + 1;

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
    if (!_isAuthenticated || _isDisposed || pcReactionEmoji(code) == null) {
      return;
    }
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
      PcLog.warn('react save failed (table post_reactions ?)',
          {'error': '$e'});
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
                const Center(
                  child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: PcMono.accent)),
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
        child: const Center(
          child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: PcMono.accent)),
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
        Icon(Icons.info_outline_rounded,
            color: PcTheme.text2(context), size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            pcTr(l10n, 'post_original_unavailable',
                "Ce post n'est plus disponible"),
            style: ThixPolicy.captionStyle
                .copyWith(color: PcTheme.text2(context)),
          ),
        ),
      ]),
    );
  }

  Widget _card(BuildContext context, NetworkPost original) {
    final l10n = AppLocalizations.of(context);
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
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                        shape: BoxShape.circle,
                        color: PcTheme.soft(context)),
                    child: ClipOval(
                      child: avatar != null
                          ? CachedNetworkImage(
                              imageUrl: avatar,
                              fit: BoxFit.cover,
                              memCacheWidth: 120)
                          : Icon(Icons.person_rounded,
                              size: 14, color: PcTheme.text2(context)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name.isEmpty
                              ? pcTr(l10n, 'post_user_fallback', 'Utilisateur')
                              : name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ThixPolicy.titleStyle.copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: PcTheme.text(context)),
                        ),
                        Text(
                          pcTimeAgo(context, original.createdAt),
                          style: ThixPolicy.captionStyle.copyWith(
                              fontSize: 10, color: PcTheme.text2(context)),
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
                      fontSize: 13,
                      height: 1.4,
                      color: PcTheme.text(context)),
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
            child: Icon(Icons.broken_image_outlined,
                color: PcTheme.text2(context)),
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
            border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
          ),
          child: Icon(
            icon,
            size: 14,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// TUILE VIDÉO (thumbnail + play)
// ============================================================================
class PcVideoThumbTile extends StatefulWidget {
  final String videoUrl;
  final VoidCallback onTap;
  const PcVideoThumbTile(
      {super.key, required this.videoUrl, required this.onTap});
  @override
  State<PcVideoThumbTile> createState() => _PcVideoThumbTileState();
}

class _PcVideoThumbTileState extends State<PcVideoThumbTile> {
  Uint8List? _thumb;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final bytes = await VideoThumbnail.thumbnailData(
        video: widget.videoUrl,
        imageFormat: ImageFormat.JPEG,
        quality: 70,
        maxWidth: 480,
      ).timeout(PcConfig.videoThumbTimeout);
      if (mounted && bytes != null) {
        setState(() {
          _thumb = bytes;
          _loading = false;
        });
      } else if (mounted) {
        setState(() => _loading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.mediumImpact();
        widget.onTap();
      },
      child: Stack(fit: StackFit.expand, children: [
        if (_thumb != null)
          Image.memory(_thumb!, fit: BoxFit.cover)
        else
          Container(
            color: PcTheme.soft(context),
            child: _loading
                ? Center(
                    child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: PcMono.accent)))
                : Icon(Icons.videocam_rounded,
                    size: 32, color: PcTheme.text2(context)),
          ),
        DecoratedBox(
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.2)),
        ),
        Center(
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.6),
              shape: BoxShape.circle,
              border:
                  Border.all(color: Colors.white.withValues(alpha: 0.6), width: 2),
            ),
            child:
                const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 30),
          ),
        ),
      ]),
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
      {super.key, required this.imageUrls, this.initialIndex = 0});
  @override
  State<PcFullScreenGallery> createState() => _PcFullScreenGalleryState();
}

class _PcFullScreenGalleryState extends State<PcFullScreenGallery> {
  late PageController _pc;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.imageUrls.length - 1);
    _pc = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(children: [
          PageView.builder(
            controller: _pc,
            itemCount: widget.imageUrls.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (c, i) => Center(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: CachedNetworkImage(
                  imageUrl: widget.imageUrls[i],
                  fit: BoxFit.contain,
                  placeholder: (_, __) => const SizedBox(
                    width: 40,
                    height: 40,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  ),
                  errorWidget: (_, __, ___) => const Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white54,
                      size: 60),
                ),
              ),
            ),
          ),
          Positioned(
            top: 8,
            left: 8,
            child: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close_rounded, color: Colors.white),
            ),
          ),
          if (widget.imageUrls.length > 1)
            Positioned(
              bottom: 16,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    '${_index + 1} / ${widget.imageUrls.length}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
        ]),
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
  State<PcFullScreenVideoPlayer> createState() =>
      _PcFullScreenVideoPlayerState();
}

class _PcFullScreenVideoPlayerState extends State<PcFullScreenVideoPlayer> {
  late VideoPlayerController _controller;
  bool _ready = false;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
    _controller.initialize().then((_) {
      if (mounted) {
        setState(() => _ready = true);
        _controller.play();
      }
    }).catchError((e) {
      debugPrint('[Video] init error: $e');
      if (mounted) setState(() => _error = true);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(children: [
          Center(
            child: _error
                ? const Icon(Icons.broken_image_outlined,
                    color: Colors.white54, size: 60)
                : _ready
                    ? AspectRatio(
                        aspectRatio: _controller.value.aspectRatio,
                        child: VideoPlayer(_controller))
                    : const CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
          ),
          Positioned(
            top: 8,
            left: 8,
            child: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close_rounded, color: Colors.white),
            ),
          ),
          if (_ready)
            Positioned(
              bottom: 16,
              left: 16,
              right: 16,
              child: Row(children: [
                IconButton(
                  onPressed: () {
                    if (_controller.value.isPlaying) {
                      _controller.pause();
                    } else {
                      _controller.play();
                    }
                    setState(() {});
                  },
                  icon: Icon(
                      _controller.value.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: Colors.white),
                ),
                Expanded(
                    child: VideoProgressIndicator(_controller,
                        allowScrubbing: true)),
              ]),
            ),
        ]),
      ),
    );
  }
}

// ============================================================================
// LINK PREVIEW
// ============================================================================
class PcLinkPreview extends ConsumerWidget {
  final String url;
  final bool hasMedia;
  const PcLinkPreview({super.key, required this.url, this.hasMedia = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uri = Uri.tryParse(url);
    if (uri == null) return const SizedBox.shrink();
    final host = uri.host.replaceFirst('www.', '');
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        HapticFeedback.selectionClick();
        final u = Uri.parse(url);
        if (await canLaunchUrl(u)) {
          await launchUrl(u, mode: LaunchMode.externalApplication);
        }
      },
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: PcTheme.soft(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: PcTheme.line(context)),
        ),
        child: Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: PcMono.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.link_rounded, size: 18, color: PcMono.accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(host,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ThixPolicy.labelStyle.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: PcTheme.text(context))),
                Text(url,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ThixPolicy.captionStyle.copyWith(
                        fontSize: 10.5, color: PcTheme.text2(context))),
              ],
            ),
          ),
          Icon(Icons.open_in_new_rounded,
              size: 14, color: PcTheme.text2(context)),
        ]),
      ),
    );
  }
}

// ============================================================================
// LECTEUR AUDIO
// ============================================================================
class PcAudioPlayer extends StatefulWidget {
  final String audioUrl;
  final int? duration;
  const PcAudioPlayer({super.key, required this.audioUrl, this.duration});
  @override
  State<PcAudioPlayer> createState() => _PcAudioPlayerState();
}

class _PcAudioPlayerState extends State<PcAudioPlayer> {
  final _player = AudioPlayer();
  bool _playing = false;
  Duration _position = Duration.zero;
  Duration _total = Duration.zero;
  StreamSubscription? _posSub;
  StreamSubscription? _durSub;
  StreamSubscription? _stateSub;

  @override
  void initState() {
    super.initState();
    if (widget.duration != null && widget.duration! > 0) {
      _total = Duration(seconds: widget.duration!);
    }
    _posSub = _player.onPositionChanged.listen((p) {
      if (mounted) setState(() => _position = p);
    });
    _durSub = _player.onDurationChanged.listen((d) {
      if (mounted) setState(() => _total = d);
    });
    _stateSub = _player.onPlayerStateChanged.listen((s) {
      if (mounted) setState(() => _playing = s == PlayerState.playing);
    });
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _durSub?.cancel();
    _stateSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    HapticFeedback.selectionClick();
    if (_playing) {
      await _player.pause();
    } else {
      await _player.play(UrlSource(widget.audioUrl));
    }
  }

  String _fmt(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final progress = _total.inMilliseconds > 0
        ? (_position.inMilliseconds / _total.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: PcTheme.soft(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PcTheme.line(context)),
      ),
      child: Row(children: [
        GestureDetector(
          onTap: _toggle,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: [PcMono.accentSoft, PcMono.accent]),
              shape: BoxShape.circle,
            ),
            child: Icon(
                _playing
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                color: Colors.white,
                size: 20),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LinearProgressIndicator(
                value: progress,
                minHeight: 3,
                backgroundColor: PcTheme.line(context),
                valueColor: AlwaysStoppedAnimation(PcMono.accent),
              ),
              const SizedBox(height: 4),
              Row(children: [
                Text(_fmt(_position),
                    style: ThixPolicy.captionStyle.copyWith(
                        fontSize: 10, color: PcTheme.text2(context))),
                const Spacer(),
                Text(_fmt(_total),
                    style: ThixPolicy.captionStyle.copyWith(
                        fontSize: 10, color: PcTheme.text2(context))),
              ]),
            ],
          ),
        ),
      ]),
    );
  }
}

// ============================================================================
// STACK DES LIKERS
// ============================================================================
class PcLikersStack extends StatelessWidget {
  final int count;
  final String postId;
  final bool isLikedByMe;
  final AppLocalizations l10n;
  const PcLikersStack({
    super.key,
    required this.count,
    required this.postId,
    required this.isLikedByMe,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    final display = count > 5 ? 5 : count;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(children: [
        SizedBox(
          width: display * 18.0 + 8,
          height: 24,
          child: Stack(
            children: List.generate(display, (i) {
              return Positioned(
                left: i * 18.0,
                top: 0,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: PcTheme.soft(context),
                    border: Border.all(color: PcTheme.card(context), width: 2),
                  ),
                  child: Icon(Icons.person_rounded,
                      size: 12, color: PcTheme.text2(context)),
                ),
              );
            }),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '${pcCount(count)} ${pcTr(l10n, 'post_likers_suffix', count > 1 ? 'mentions' : 'mention')}',
          style: ThixPolicy.captionStyle.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: PcTheme.text2(context),
          ),
        ),
      ]),
    );
  }
}

// ============================================================================
// BOUTON D'ACTION (barre inférieure)
// ============================================================================
class PcActionBtn extends StatelessWidget {
  final IconData? icon;
  final Widget? iconWidget;
  final String? label;
  final Widget? labelWidget;
  final Color color;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String semanticsLabel;
  const PcActionBtn({
    super.key,
    this.icon,
    this.iconWidget,
    this.label,
    this.labelWidget,
    required this.color,
    this.onTap,
    this.onLongPress,
    required this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    Widget displayIcon = iconWidget ??
        (icon != null
            ? Icon(icon, size: 20, color: color)
            : const SizedBox.shrink());
    Widget? displayLabel;
    if (labelWidget != null) {
      displayLabel = labelWidget;
    } else if (label != null && label!.isNotEmpty) {
      displayLabel = Text(label!,
          style: ThixPolicy.labelStyle
              .copyWith(fontSize: 11, fontWeight: FontWeight.w600, color: color));
    }
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              displayIcon,
              if (displayLabel != null) ...[
                const SizedBox(width: 5),
                displayLabel,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// BADGES (style / static / pulsing)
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: style.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: style.color.withValues(alpha: 0.35)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(style.icon, size: 11, color: style.color),
        const SizedBox(width: 5),
        Text(label,
            style: ThixPolicy.captionStyle.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: style.color,
                letterSpacing: 0.3)),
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
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200))
    ..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (c, child) {
        final v = 0.7 + (_c.value * 0.3);
        return Opacity(opacity: v, child: child);
      },
      child: PcStaticBadgeChip(style: widget.style, label: widget.label),
    );
  }
}

// ============================================================================
// BANDEAU LIVE (hôte audio space, optionnel en haut du 1er post)
// ============================================================================
class PcSpaceLiveBandHost extends StatelessWidget {
  const PcSpaceLiveBandHost({super.key});
  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
