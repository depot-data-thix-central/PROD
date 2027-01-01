// lib/presentation/network/widgets/post_card.dart
//
// PostCard — v11 THIX HUB (charte Émeraude Glass + animations + édition photos)
// ✅ Charte émeraude (via PcMono.accent → ThixPolicy.emerald)
// ✅ "Voir plus" fluide (AnimatedCrossFade)
// ✅ Sondage animé (AnimatedContainer)
// ✅ Bounce signet + rotation repost
// ✅ Édition des photos (owner : supprimer / ajouter)
// ✅ Toutes les features v10 conservées (double-tap, réactions, cache, poll…)
import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:thix_id/core/theme/thix_design_policy.dart';
import 'package:thix_id/features/network/data/network_service_provider.dart';
import 'package:thix_id/features/network/presentation/providers/feed_provider.dart';
import 'package:thix_id/features/network/presentation/providers/user_profile_providers.dart';
import 'package:thix_id/l10n/app_localizations.dart';
import 'package:thix_id/models/certification_tier.dart';
import 'package:thix_id/models/network_post.dart';
import 'package:thix_id/presentation/certification/widgets/certification_name_badge.dart';
import 'package:thix_id/presentation/network/widgets/post_card_parts.dart';
import 'package:thix_id/presentation/network/widgets/post_share_sheet.dart';

export 'package:thix_id/presentation/network/widgets/post_card_parts.dart'
    show postItemProvider, PostItemNotifier;

class PostCard extends ConsumerStatefulWidget {
  final NetworkPost post;
  final String currentProfileId;
  final VoidCallback? onLike;
  final VoidCallback? onComment;
  final VoidCallback? onTap;
  final VoidCallback? onShare;
  final VoidCallback? onRefresh;
  final VoidCallback? onPin;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onSave;
  final bool isFollowingAuthor;
  final VoidCallback? onFollow;
  final bool isFirst;

  const PostCard({
    super.key,
    required this.post,
    required this.currentProfileId,
    this.onLike,
    this.onComment,
    this.onTap,
    this.onShare,
    this.onRefresh,
    this.onPin,
    this.onEdit,
    this.onDelete,
    this.onSave,
    this.isFollowingAuthor = false,
    this.onFollow,
    this.isFirst = false,
  });

  @override
  ConsumerState<PostCard> createState() => _PostCardState();
}

class _PostCardState extends ConsumerState<PostCard> {
  late final List<Override> _overrides;
  WidgetRef? _innerRef;

  bool _isReposting = false;
  bool _isExpanded = false;
  bool _pollVoteBusy = false;
  final _quoteController = TextEditingController();
  bool _isFollowingLocal = false;
  bool _followBusy = false;
  DateTime? _lastFollowTap;
  DateTime? _lastVoteTap;
  DateTime? _lastReportSubmit;
  DateTime? _lastRepostSubmit;
  bool _impressionRegistered = false;
  Timer? _impressionDebounce;
  DateTime? _lastContentUpdate;

  bool _loveBurst = false;
  Timer? _burstTimer;

  // ✅ NOUVEAU — animations
  bool _saveBounce = false;
  Timer? _saveBounceTimer;
  bool _repostSpinning = false;
  Timer? _repostSpinTimer;

  // ✅ NOUVEAU — édition locale des images (override optimiste)
  List<String>? _localImageUrls;
  List<String>? _localVideoUrls;

  final GlobalKey _likeKey = GlobalKey();

  List<InlineSpan>? _cachedFullSpans;
  List<InlineSpan>? _cachedTruncatedSpans;
  List<List<InlineSpan>>? _cachedParagraphSpans;
  bool _isMultiParagraph = false;
  bool _isTruncatable = false;
  String _displayContent = '';
  String? _previewUrl;
  final List<GestureRecognizer> _recognizers = [];
  String? _parsedKey;

  static const Map<String, PcBadgeStyle> _badgeStyles = {
    'urgent': PcBadgeStyle(Color(0xFFE53935), Icons.priority_high_rounded,
        pulse: true),
    'alert': PcBadgeStyle(Color(0xFFD84315), Icons.warning_amber_rounded,
        pulse: true),
    'flash': PcBadgeStyle(Color(0xFFF57C00), Icons.bolt_rounded),
    'important':
        PcBadgeStyle(Color(0xFFF9A825), Icons.error_outline_rounded),
    'info': PcBadgeStyle(Color(0xFF1E88E5), Icons.info_outline_rounded),
    'new': PcBadgeStyle(Color(0xFF43A047), Icons.fiber_new_rounded),
    'official': PcBadgeStyle(PcMono.accent, Icons.verified_rounded),
    'event': PcBadgeStyle(Color(0xFF8E24AA), Icons.celebration_rounded),
    'promo': PcBadgeStyle(Color(0xFF00897B), Icons.local_offer_rounded),
    'reminder': PcBadgeStyle(Color(0xFF3949AB), Icons.alarm_rounded),
  };

  bool get _isAuthenticated =>
      Supabase.instance.client.auth.currentUser != null;

  @override
  void initState() {
    super.initState();
    _isFollowingLocal = widget.isFollowingAuthor;
    _overrides = [
      postItemProvider
          .overrideWith((ref) => PostItemNotifier(widget.post, ref))
    ];
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _registerImpression(widget.post.id));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final key = '${Localizations.localeOf(context)}_${PcTheme.dark(context)}';
    if (_parsedKey != key) {
      _parsedKey = key;
      _cacheParsedContent();
    }
  }

  @override
  void didUpdateWidget(covariant PostCard old) {
    super.didUpdateWidget(old);
    if (old.isFollowingAuthor != widget.isFollowingAuthor) {
      _isFollowingLocal = widget.isFollowingAuthor;
    }
    if (old.post.content != widget.post.content) {
      final now = DateTime.now();
      if (_lastContentUpdate == null ||
          now.difference(_lastContentUpdate!) > PcConfig.contentDebounce) {
        _lastContentUpdate = now;
        _cacheParsedContent();
      }
    }
    // ✅ Si le parent fournit de nouvelles images, on abandonne notre override local
    if (old.post.imageUrls.toString() != widget.post.imageUrls.toString() ||
        old.post.videoUrls.toString() != widget.post.videoUrls.toString()) {
      _localImageUrls = null;
      _localVideoUrls = null;
    }
  }

  @override
  void dispose() {
    _disposeRecognizers();
    _quoteController.dispose();
    _impressionDebounce?.cancel();
    _burstTimer?.cancel();
    _saveBounceTimer?.cancel();
    _repostSpinTimer?.cancel();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      try {
        r.dispose();
      } catch (_) {}
    }
    _recognizers.clear();
  }

  bool _throttle(
      DateTime? Function() get, void Function(DateTime) set, Duration window) {
    final now = DateTime.now();
    final last = get();
    if (last != null && now.difference(last) < window) return false;
    set(now);
    return true;
  }

  bool _throttleFollow() => _throttle(
      () => _lastFollowTap, (t) => _lastFollowTap = t, PcConfig.followThrottle);
  bool _throttleVote() => _throttle(
      () => _lastVoteTap, (t) => _lastVoteTap = t, PcConfig.voteThrottle);
  bool _throttleReport() => _throttle(() => _lastReportSubmit,
      (t) => _lastReportSubmit = t, PcConfig.reportThrottle);
  bool _throttleRepost() => _throttle(() => _lastRepostSubmit,
      (t) => _lastRepostSubmit = t, PcConfig.repostThrottle);

  // ── Texte ──
  String _truncate(String content) {
    var t = content;
    final lines = t.split('\n');
    if (lines.length > PcConfig.maxContentLines) {
      t = lines.take(PcConfig.maxContentLines).join('\n');
    }
    if (t.length > PcConfig.maxContentChars) {
      t = t.substring(0, PcConfig.maxContentChars);
      final lastSpace = t.lastIndexOf(RegExp(r'\s'));
      if (lastSpace > 0) t = t.substring(0, lastSpace);
    }
    return t.trimRight();
  }

  List<String> _splitParagraphs(String c) => c
      .split(RegExp(r'\n{2,}'))
      .map((p) => p.trim())
      .where((p) => p.isNotEmpty)
      .toList();

  String _stripFirstUrl(String c) {
    final m = kUrlFinder.firstMatch(c);
    if (m == null) return c;
    var s = c.replaceRange(m.start, m.end, '');
    s = s
        .replaceAll(RegExp(r'[ \t]+\n'), '\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n');
    return s.trim();
  }

  String? _extractFirstUrl(String content) {
    final match = kUrlFinder.firstMatch(content);
    var url = match?.group(0);
    if (url == null) return null;
    url = url.replaceAll(kUrlTrailingPunct, '');
    url = pcNormalizeUrl(url);
    return PcValidators.isValidUrl(url) ? url : null;
  }

  // ════════════════════════════════════════════════════════════════════
  // CACHE DU CONTENU + « VOIR PLUS » INLINE
  // ════════════════════════════════════════════════════════════════════
  void _cacheParsedContent() {
    final raw = PcValidators.sanitize(widget.post.content);
    _previewUrl = _extractFirstUrl(raw);
    final content = _previewUrl != null ? _stripFirstUrl(raw) : raw;
    _displayContent = content;
    final l10n = AppLocalizations.of(context);
    final baseStyle = ThixPolicy.bodyStyle.copyWith(
        color: PcTheme.text(context), fontSize: 14, height: 1.45);

    _disposeRecognizers();
    _cachedFullSpans = _parseContent(content, baseStyle, 0, l10n);
    final paras = _splitParagraphs(content);
    _isMultiParagraph = paras.length > 1;
    _cachedParagraphSpans = _isMultiParagraph
        ? paras.map((p) => _parseContent(p, baseStyle, 0, l10n)).toList()
        : null;

    final truncated = _truncate(content);
    _isTruncatable = truncated.length < content.length;

    if (_isTruncatable) {
      final tSpans = _parseContent(truncated, baseStyle, 0, l10n);
      final moreRec = TapGestureRecognizer()
        ..onTap = () {
          HapticFeedback.selectionClick();
          if (mounted) setState(() => _isExpanded = true);
        };
      _recognizers.add(moreRec);
      tSpans.add(TextSpan(
        text: ' … ${pcTr(l10n, 'post_see_more', 'voir plus')}',
        style: baseStyle.copyWith(
            color: PcMono.accent, fontWeight: FontWeight.w800),
        recognizer: moreRec,
      ));
      _cachedTruncatedSpans = tSpans;

      final fSpans =
          List<InlineSpan>.from(_cachedFullSpans ?? const <InlineSpan>[]);
      final lessRec = TapGestureRecognizer()
        ..onTap = () {
          HapticFeedback.selectionClick();
          if (mounted) setState(() => _isExpanded = false);
        };
      _recognizers.add(lessRec);
      fSpans.add(TextSpan(
        text: '  ${pcTr(l10n, 'post_see_less', 'voir moins')}',
        style: baseStyle.copyWith(
            color: PcTheme.text2(context), fontWeight: FontWeight.w700),
        recognizer: lessRec,
      ));
      _cachedFullSpans = fSpans;
    } else {
      _cachedTruncatedSpans = _cachedFullSpans;
    }
  }

  // ════════════════════════════════════════════════════════════════════
  // PARSAGE RICHE : mentions / hashtags / liens
  // ════════════════════════════════════════════════════════════════════
  List<InlineSpan> _parseContent(
      String content, TextStyle baseStyle, int depth, AppLocalizations l10n) {
    if (depth > PcConfig.maxParseDepth || content.isEmpty) {
      return [TextSpan(text: content, style: baseStyle)];
    }
    final spans = <InlineSpan>[];
    var lastIndex = 0;

    final mentionStyle = baseStyle.copyWith(
      color: PcMono.accent,
      fontWeight: FontWeight.w800,
      background: Paint()..color = PcMono.accent.withValues(alpha: 0.10),
    );
    final tagStyle = baseStyle.copyWith(
      color: PcMono.accentDeep,
      fontWeight: FontWeight.w800,
      background: Paint()..color = PcMono.accentSoft.withValues(alpha: 0.18),
    );
    final linkStyle = baseStyle.copyWith(
      color: PcMono.accent,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
      decorationColor: PcMono.accent.withValues(alpha: 0.55),
      decorationThickness: 1.1,
      decorationStyle: TextDecorationStyle.solid,
    );

    for (final match in kRichContentRegex.allMatches(content)) {
      if (match.start > lastIndex) {
        spans.add(TextSpan(
            text: content.substring(lastIndex, match.start),
            style: baseStyle));
      }
      if (match.group(1) != null) {
        final hex = match.group(1)!.replaceFirst('#', '');
        final inner = match.group(2) ?? '';
        Color color;
        try {
          color =
              Color(int.parse(hex.length == 8 ? hex : 'FF$hex', radix: 16));
        } catch (_) {
          color = baseStyle.color ?? PcTheme.text(context);
        }
        spans.addAll(_parseContent(inner, baseStyle.copyWith(color: color),
            depth + 1, l10n));
      } else if (match.group(3) != null) {
        spans.addAll(_parseContent(match.group(3)!,
            baseStyle.copyWith(fontWeight: FontWeight.bold), depth + 1, l10n));
      } else if (match.group(4) != null) {
        spans.addAll(_parseContent(match.group(4)!,
            baseStyle.copyWith(fontStyle: FontStyle.italic), depth + 1, l10n));
      } else if (match.group(5) != null) {
        final username = match.group(5)!;
        final rec = TapGestureRecognizer()
          ..onTap = () => _openMention(username);
        _recognizers.add(rec);
        spans.add(TextSpan(
          text: ' @$username ',
          style: mentionStyle,
          recognizer: rec,
          semanticsLabel: l10n.t('post_mention', args: [username]),
        ));
      } else if (match.group(6) != null) {
        final tag = match.group(6)!;
        final rec = TapGestureRecognizer()
          ..onTap = () {
            if (!mounted) return;
            HapticFeedback.selectionClick();
            context.push('/hashtag/$tag');
          };
        _recognizers.add(rec);
        spans.add(TextSpan(
          text: ' #$tag ',
          style: tagStyle,
          recognizer: rec,
          semanticsLabel: l10n.t('post_hashtag', args: [tag]),
        ));
      } else if (match.group(7) != null) {
        var raw = match.group(7)!;
        var trailing = '';
        final punct = kUrlTrailingPunct.firstMatch(raw);
        if (punct != null) {
          trailing = punct.group(0)!;
          raw = raw.substring(0, punct.start);
        }
        final url = pcNormalizeUrl(raw);
        if (PcValidators.isValidRichTextUrl(url)) {
          final rec = TapGestureRecognizer()
            ..onTap = () async {
              if (!mounted) return;
              HapticFeedback.selectionClick();
              final uri = Uri.parse(url);
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            };
          _recognizers.add(rec);
          spans.add(TextSpan(
            text: raw,
            style: linkStyle,
            recognizer: rec,
            semanticsLabel: l10n.t('post_link'),
          ));
        } else {
          spans.add(TextSpan(text: raw, style: baseStyle));
        }
        if (trailing.isNotEmpty) {
          spans.add(TextSpan(text: trailing, style: baseStyle));
        }
      }
      lastIndex = match.end;
    }
    if (lastIndex < content.length) {
      spans.add(TextSpan(
          text: content.substring(lastIndex), style: baseStyle));
    }
    return spans;
  }

  Color? _parseColor(String? hexColor) {
    if (hexColor == null || hexColor.isEmpty) return null;
    final hex = hexColor.replaceAll('#', '');
    if (hex.length != 6 && hex.length != 8) return null;
    try {
      return Color(int.parse(hex.length == 6 ? 'FF$hex' : hex, radix: 16));
    } catch (_) {
      return null;
    }
  }

  // ── Navigation ──
  Future<void> _openComments(String postId) async {
    if (!mounted || !PcValidators.isValidId(postId)) return;
    HapticFeedback.mediumImpact();
    try {
      await context.push('/network/comments/$postId');
    } catch (e) {
      PcLog.warn('open comments failed', {'error': '$e'});
    }
    if (mounted) {
      _innerRef?.read(postItemProvider.notifier).refreshCounts(force: true);
    }
  }

  void _openProfile(String userId) {
    if (!mounted || !PcValidators.isValidId(userId)) return;
    HapticFeedback.selectionClick();
    context.push('/network/profile/$userId');
  }

  Future<void> _openMention(String username) async {
    if (!mounted) return;
    HapticFeedback.selectionClick();
    try {
      final res = await Supabase.instance.client
          .from('profiles')
          .select('id')
          .ilike('thix_chat', '@$username')
          .limit(1)
          .maybeSingle()
          .timeout(PcConfig.networkTimeout);
      final id = res?['id']?.toString();
      if (!mounted) return;
      if (PcValidators.isValidId(id)) {
        context.push('/network/profile/$id');
      } else {
        pcToast(context, 'Profil @$username introuvable');
      }
    } catch (_) {
      if (mounted) {
        pcToast(context, "Impossible d'ouvrir @$username",
            bg: ThixPolicy.danger);
      }
    }
  }

  void _openGallery(int initialIndex, List<String> urls) {
    if (!mounted || urls.isEmpty) return;
    HapticFeedback.mediumImpact();
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PcFullScreenGallery(
          imageUrls: urls,
          initialIndex: initialIndex.clamp(0, urls.length - 1)),
    ));
  }

  void _openVideoFullScreen(String url) {
    if (!mounted || !PcValidators.isValidUrl(url)) return;
    HapticFeedback.mediumImpact();
    Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => PcFullScreenVideoPlayer(videoUrl: url)));
  }

  // ── DOUBLE-TAP = LIKE ❤️ AVEC BURST VERT ──
  void _doubleTapLike(NetworkPost post, WidgetRef ref) {
    if (!_isAuthenticated) return;
    HapticFeedback.mediumImpact();
    if (!post.isLiked) ref.read(postItemProvider.notifier).toggleLike();
    setState(() => _loveBurst = true);
    _burstTimer?.cancel();
    _burstTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _loveBurst = false);
    });
  }

  // ── Animations utilitaires ──
  void _triggerSaveBounce() {
    setState(() => _saveBounce = true);
    _saveBounceTimer?.cancel();
    _saveBounceTimer = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _saveBounce = false);
    });
  }

  void _triggerRepostSpin() {
    setState(() => _repostSpinning = true);
    _repostSpinTimer?.cancel();
    _repostSpinTimer = Timer(const Duration(milliseconds: 600), () {
      if (mounted) setState(() => _repostSpinning = false);
    });
  }

  // ── Partage ──
  String _shareExcerpt(NetworkPost post) {
    final c =
        PcValidators.sanitizeLine(pcPlainText(post.content), maxLength: 140);
    return c.isEmpty ? 'Découvrez ce post sur THIX Hub' : c;
  }

  String? _shareImage(NetworkPost post) => post.imageUrls.isNotEmpty
      ? pcSafeImageUrl(post.imageUrls.first)
      : null;

  void _sharePost(NetworkPost post) {
    PostShareSheet.show(context,
        postId: post.id,
        postExcerpt: _shareExcerpt(post),
        imageUrl: _shareImage(post));
  }

  // ── Pin ──
  Future<void> _togglePin(
      NetworkPost post, WidgetRef ref, AppLocalizations l10n) async {
    if (!_isAuthenticated) return;
    HapticFeedback.selectionClick();
    final wasPinned = post.isPinned;
    try {
      final service = ref.read(networkServiceProvider);
      if (wasPinned) {
        await service.unpinPost(post.id).timeout(PcConfig.networkTimeout);
      } else {
        await service.pinPost(post.id).timeout(PcConfig.networkTimeout);
      }
      if (!mounted) return;
      pcToast(
        context,
        wasPinned
            ? pcTr(l10n, 'post_unpinned', 'Post désépinglé')
            : pcTr(l10n, 'post_pinned_ok', 'Post épinglé sur votre profil'),
        bg: ThixPolicy.success,
      );
      widget.onRefresh?.call();
    } catch (e) {
      PcLog.error('togglePin failed', {'postId': post.id});
      if (mounted) {
        pcToast(context, 'Erreur : ${e.toString().split('\n').first}',
            bg: ThixPolicy.danger);
      }
    }
  }

  // ════════════════════════════════════════════════════════════════════
  // ✅ NOUVEAU — ÉDITION DES PHOTOS
  // ════════════════════════════════════════════════════════════════════
  Future<void> _editImages(
      NetworkPost post, WidgetRef ref, AppLocalizations l10n) async {
    if (!_isAuthenticated || widget.currentProfileId != post.userId) return;

    final currentUrls = [
      ...(_localImageUrls ?? post.imageUrls),
      ...(_localVideoUrls ?? post.videoUrls),
    ];
    if (currentUrls.isEmpty) return;

    HapticFeedback.selectionClick();

    final newUrls = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ImageEditorSheet(initialUrls: currentUrls),
    );

    if (newUrls == null || !mounted) return;
    if (newUrls.join('|') == currentUrls.join('|')) return;

    final newImageUrls = newUrls.where((u) => !pcIsVideoUrl(u)).toList();
    final newVideoUrls = newUrls.where((u) => pcIsVideoUrl(u)).toList();

    try {
      // ⚠️ Requiert: NetworkService.updatePostMedia(String postId, {List<String>? imageUrls, List<String>? videoUrls})
      await ref.read(networkServiceProvider).updatePostMedia(
            post.id,
            imageUrls: newImageUrls,
            videoUrls: newVideoUrls,
          ).timeout(PcConfig.networkTimeout);

      if (!mounted) return;
      setState(() {
        _localImageUrls = newImageUrls;
        _localVideoUrls = newVideoUrls;
      });
      pcToast(context, 'Photos modifiées', bg: ThixPolicy.success);
      widget.onRefresh?.call();
    } catch (e) {
      PcLog.error('updatePostMedia failed', {'postId': post.id});
      if (mounted) {
        pcToast(context,
            'Erreur : ${e.toString().split('\n').first}',
            bg: ThixPolicy.danger);
      }
    }
  }

  // ── Contenu ──
  Widget _buildPostContent(NetworkPost post, AppLocalizations l10n) {
    if (post.content.isEmpty) return const SizedBox.shrink();
    final bgColor = _parseColor(post.bgColor);
    if (bgColor != null) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 32),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              bgColor.withValues(alpha: 0.9),
              bgColor.withValues(alpha: 0.7)
            ],
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          PcValidators.sanitize(post.content),
          textAlign: TextAlign.center,
          style: ThixPolicy.h2Style.copyWith(
            color: Colors.white,
            fontSize: 20,
            height: 1.3,
            shadows: [
              Shadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 6,
                  offset: const Offset(0, 2))
            ],
          ),
        ),
      );
    }

    final hasMedia = post.hasImages || post.hasVideos;
    final preview = _previewUrl != null
        ? Padding(
            padding: EdgeInsets.only(top: _displayContent.isEmpty ? 0 : 10),
            child: PcLinkPreview(url: _previewUrl!, hasMedia: hasMedia),
          )
        : const SizedBox.shrink();

    if (_displayContent.isEmpty) return preview;

    // ✅ AnimatedCrossFade pour un "voir plus" fluide
    final truncatedView =
        Text.rich(TextSpan(children: _cachedTruncatedSpans ?? []));

    Widget expandedView;
    if (_isMultiParagraph && _cachedParagraphSpans != null) {
      final list = _cachedParagraphSpans!;
      expandedView = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int i = 0; i < list.length; i++) ...[
            Text.rich(TextSpan(children: list[i])),
            if (i < list.length - 1) const SizedBox(height: 10),
          ],
          if (_isTruncatable)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _isExpanded = false);
              },
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  l10n.t('post_see_less'),
                  style: ThixPolicy.labelStyle.copyWith(
                      color: PcMono.accent,
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      );
    } else {
      expandedView =
          Text.rich(TextSpan(children: _cachedFullSpans ?? []));
    }

    final body = _isTruncatable
        ? AnimatedCrossFade(
            duration: const Duration(milliseconds: 240),
            firstCurve: Curves.easeOutCubic,
            secondCurve: Curves.easeOutCubic,
            sizeCurve: Curves.easeOutCubic,
            crossFadeState: _isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: truncatedView,
            secondChild: expandedView,
            alignment: Alignment.topCenter,
          )
        : expandedView;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      body,
      preview,
    ]);
  }

  Widget _buildPostBadge(NetworkPost post, AppLocalizations l10n) {
    if (!post.hasBadge) return const SizedBox.shrink();
    final style = _badgeStyles[post.postBadge];
    if (style == null) return const SizedBox.shrink();
    final label = pcTr(l10n, 'cp_badge_${post.postBadge}',
        post.postBadge!.toUpperCase());
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        child: style.pulse
            ? PcPulsingBadge(style: style, label: label)
            : PcStaticBadgeChip(style: style, label: label),
      ),
    );
  }

  // ── Médias : 1 photo = ratio réel ; 2+ = grille ──
  Widget _buildMedia(List<String> rawUrls, AppLocalizations l10n) {
    final urls = rawUrls.where(PcValidators.isValidUrl).toList();
    if (urls.isEmpty) return const SizedBox.shrink();
    const gap = 3.0;
    final radius = BorderRadius.circular(16);
    final imageOnly = urls.where((u) => !pcIsVideoUrl(u)).toList();
    final cacheW =
        pcCacheWidth(context, fraction: urls.length == 1 ? 1 : 0.7);

    Widget dl(String url) => Positioned(
          top: 6,
          right: 6,
          child: PcMediaChipButton(
            icon: Icons.download_rounded,
            semanticsLabel:
                pcTr(l10n, 'post_download_photo', 'Télécharger la photo'),
            onTap: () => pcDownloadMedia(context, url),
          ),
        );

    if (urls.length == 1) {
      final u = urls.first;
      if (pcIsVideoUrl(u)) {
        return ClipRRect(
          borderRadius: radius,
          child: AspectRatio(
              aspectRatio: PcConfig.videoRatio,
              child: PcVideoThumbTile(
                  videoUrl: u, onTap: () => _openVideoFullScreen(u))),
        );
      }
      return ClipRRect(
        borderRadius: radius,
        child: Stack(children: [
          PcAdaptiveImage(
              url: u,
              cacheWidth: cacheW,
              onTap: () => _openGallery(0, imageOnly)),
          dl(u),
        ]),
      );
    }

    Widget gridTile(String url) {
      if (pcIsVideoUrl(url)) {
        return PcVideoThumbTile(
            videoUrl: url, onTap: () => _openVideoFullScreen(url));
      }
      return Stack(fit: StackFit.expand, children: [
        GestureDetector(
          onTap: () => _openGallery(imageOnly.indexOf(url), imageOnly),
          child: CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            memCacheWidth: cacheW,
            fadeInDuration: const Duration(milliseconds: 100),
            placeholder: (_, __) => Container(color: PcTheme.soft(context)),
            errorWidget: (_, __, ___) => Container(
              color: PcTheme.soft(context),
              child: Icon(Icons.broken_image_outlined,
                  color: PcTheme.text2(context)),
            ),
          ),
        ),
        dl(url),
      ]);
    }

    Widget cell(int i) =>
        Expanded(child: ClipRRect(borderRadius: radius, child: gridTile(urls[i])));

    if (urls.length == 2) {
      return AspectRatio(
        aspectRatio: PcConfig.twoMediaRatio,
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          cell(0),
          const SizedBox(width: gap),
          cell(1)
        ]),
      );
    }
    return AspectRatio(
      aspectRatio: PcConfig.multiMediaRatio,
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
            flex: 3,
            child: ClipRRect(borderRadius: radius, child: gridTile(urls[0]))),
        const SizedBox(width: gap),
        Expanded(
          flex: 2,
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                    child: ClipRRect(
                        borderRadius: radius, child: gridTile(urls[1]))),
                const SizedBox(height: gap),
                Expanded(
                  child: ClipRRect(
                    borderRadius: radius,
                    child: Stack(fit: StackFit.expand, children: [
                      gridTile(urls[2]),
                      if (urls.length > 3)
                        IgnorePointer(
                          child: Container(
                            color: Colors.black54,
                            alignment: Alignment.center,
                            child: Text('+${urls.length - 3}',
                                style: ThixPolicy.h2Style.copyWith(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ),
                    ]),
                  ),
                ),
              ]),
        ),
      ]),
    );
  }

  // ── Sondage (avec barre animée) ──
  Widget _buildPollWidget(NetworkPost post, AppLocalizations l10n) {
    if (!PcValidators.isValidPollData(post.pollData)) {
      return const SizedBox.shrink();
    }
    final options = (post.pollData!['options'] as List);
    var totalVotes = 0;
    for (final opt in options) {
      totalVotes += ((opt['votes'] as List?)?.length ?? 0);
    }
    final t = PcTheme.text(context);
    final t2 = PcTheme.text2(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: PcTheme.soft(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PcTheme.line(context)),
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              const Icon(Icons.poll_rounded, size: 16, color: PcMono.accent),
              const SizedBox(width: 8),
              Text(l10n.t('post_poll_title'),
                  style: ThixPolicy.labelStyle.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                      color: t)),
              const Spacer(),
              Text('$totalVotes ${pcTr(l10n, 'post_poll_votes', 'vote(s)')}',
                  style: ThixPolicy.captionStyle.copyWith(
                      fontSize: 10.5,
                      color: t2,
                      fontWeight: FontWeight.w600)),
            ]),
            const SizedBox(height: 10),
            ...options.asMap().entries.map((entry) {
              final index = entry.key;
              final opt = entry.value;
              final text = PcValidators.sanitizeLine('${opt['text'] ?? ''}');
              final voters = (opt['votes'] as List?) ?? [];
              final pct = totalVotes > 0 ? voters.length / totalVotes : 0.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _votePoll(post, index, l10n),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: PcTheme.card(context),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: PcTheme.line(context)),
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final pctClamped = pct.clamp(0.0, 1.0);
                          return Stack(children: [
                            // ✅ Barre animée
                            Positioned(
                              left: 0,
                              top: 0,
                              bottom: 0,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 400),
                                curve: Curves.easeOutCubic,
                                width: constraints.maxWidth * pctClamped,
                                decoration: BoxDecoration(
                                  color: PcMono.accentSoft
                                      .withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                            Row(children: [
                              Expanded(
                                child: Text(text,
                                    style: ThixPolicy.bodyStyle.copyWith(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: t)),
                              ),
                              Text('${(pct * 100).toStringAsFixed(0)}%',
                                  style: ThixPolicy.labelStyle.copyWith(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: PcMono.accent)),
                            ]),
                          ]);
                        },
                      ),
                    ),
                  ),
                ),
              );
            }),
          ]),
    );
  }

  Future<void> _votePoll(
      NetworkPost post, int index, AppLocalizations l10n) async {
    if (_pollVoteBusy || !_throttleVote() || !_isAuthenticated) return;
    if (!PcValidators.isValidPollData(post.pollData)) return;
    final options = post.pollData!['options'] as List;
    if (index < 0 || index >= options.length) return;
    setState(() => _pollVoteBusy = true);
    HapticFeedback.selectionClick();
    try {
      await ref
          .read(networkServiceProvider)
          .votePoll(post.id, index)
          .timeout(PcConfig.networkTimeout);
    } catch (_) {
      PcLog.error('votePoll failed', {'postId': post.id});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(l10n.t('post_vote_error')),
            backgroundColor: ThixPolicy.danger));
      }
    } finally {
      if (mounted) setState(() => _pollVoteBusy = false);
    }
  }

  // ── Challenge ──
  Widget _buildChallengeWidget(NetworkPost post, AppLocalizations l10n) {
    final data = post.challengeData ?? <String, dynamic>{};
    final description =
        PcValidators.sanitize('${data['description'] ?? ''}');
    final participants =
        (data['participants_count'] is num) ? data['participants_count'] as num : 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: PcMono.accentSoft.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PcMono.accentSoft.withValues(alpha: 0.35)),
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: const BoxDecoration(
                    gradient: LinearGradient(
                        colors: [PcMono.accentSoft, PcMono.accent]),
                    shape: BoxShape.circle),
                child: const Icon(Icons.emoji_events_rounded,
                    color: Colors.white, size: 16),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(l10n.t('post_challenge_title'),
                    style: ThixPolicy.labelStyle.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: PcTheme.text(context))),
              ),
              Text(
                  l10n.t('post_challenge_participants',
                      args: ['$participants']),
                  style: ThixPolicy.captionStyle.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: PcTheme.text2(context))),
            ]),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(description,
                  style: ThixPolicy.bodyStyle.copyWith(
                      fontSize: 13,
                      height: 1.4,
                      color: PcTheme.text(context))),
            ],
            const SizedBox(height: 12),
            SizedBox(
              height: 40,
              child: ElevatedButton.icon(
                onPressed: () {
                  if (!_isAuthenticated) return;
                  HapticFeedback.selectionClick();
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(l10n.t('post_challenge_joined')),
                      backgroundColor: ThixPolicy.success));
                },
                style: ElevatedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: PcMono.accent,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                label: Text(l10n.t('post_challenge_cta'),
                    style: ThixPolicy.labelStyle.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 11.5,
                        letterSpacing: 0.3)),
              ),
            ),
          ]),
    );
  }

  // ── Signalement ──
  static const List<String> _reportReasonCodes = [
    'spam',
    'nudity',
    'violence',
    'harassment',
    'misinformation',
    'impersonation',
    'inappropriate',
    'other',
  ];

  Future<void> _showReportDialog(
      NetworkPost post, AppLocalizations l10n) async {
    if (!_isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(l10n.t('report_error_auth')),
          backgroundColor: ThixPolicy.danger));
      return;
    }
    String? selected;
    final detailsController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Row(children: [
            const Icon(Icons.flag_outlined, color: ThixPolicy.danger, size: 20),
            const SizedBox(width: 8),
            Expanded(
                child: Text(l10n.t('report_title'),
                    style: ThixPolicy.titleStyle
                        .copyWith(fontSize: 15, fontWeight: FontWeight.bold))),
          ]),
          content: SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.t('report_prompt'),
                      style: ThixPolicy.bodyStyle
                          .copyWith(fontSize: 12.5, height: 1.4)),
                  const SizedBox(height: 14),
                  Text(l10n.t('report_reason_label'),
                      style: ThixPolicy.labelStyle
                          .copyWith(fontWeight: FontWeight.bold, fontSize: 11.5)),
                  const SizedBox(height: 8),
                  DropdownButton<String>(
                    value: selected,
                    isExpanded: true,
                    hint: Text(l10n.t('report_reason_hint'),
                        style: ThixPolicy.bodyStyle.copyWith(fontSize: 12.5)),
                    items: _reportReasonCodes
                        .map((c) => DropdownMenuItem(
                            value: c,
                            child: Text(l10n.t('reason_$c'),
                                style: ThixPolicy.bodyStyle
                                    .copyWith(fontSize: 12.5))))
                        .toList(),
                    onChanged: (v) => setDialogState(() => selected = v),
                  ),
                  const SizedBox(height: 14),
                  Text(l10n.t('report_details_label'),
                      style: ThixPolicy.labelStyle
                          .copyWith(fontWeight: FontWeight.bold, fontSize: 11.5)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: detailsController,
                    maxLines: 3,
                    maxLength: PcConfig.maxReportDetailsLength,
                    decoration: InputDecoration(
                      hintText: l10n.t('report_details_hint'),
                      filled: true,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: PcMono.accent, width: 1.5)),
                      counterText: '',
                    ),
                  ),
                ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialogCtx, false),
                child: Text(l10n.t('report_cancel'))),
            ElevatedButton(
              onPressed:
                  selected == null ? null : () => Navigator.pop(dialogCtx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: ThixPolicy.danger,
                foregroundColor: Colors.white,
                disabledBackgroundColor:
                    ThixPolicy.danger.withValues(alpha: 0.3),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(l10n.t('report_submit')),
            ),
          ],
        ),
      ),
    );
    final details = PcValidators.sanitize(detailsController.text.trim(),
        maxLength: PcConfig.maxReportDetailsLength);
    detailsController.dispose();
    if (confirmed != true || selected == null || !_throttleReport()) return;
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(l10n.t('report_error_auth')),
            backgroundColor: ThixPolicy.danger));
      }
      return;
    }
    try {
      await Supabase.instance.client
          .from('post_reports')
          .insert(<String, dynamic>{
        'post_id': post.id,
        'reporter_id': uid,
        'reason_code': selected,
        'details': details,
        'status': 'pending',
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
      if (mounted) {
        pcToast(context, l10n.t('report_sent'), bg: ThixPolicy.success);
      }
    } catch (e) {
      PcLog.error('Report insert failed', {'postId': post.id});
      final dup = e.toString().contains('duplicate key') ||
          e.toString().contains('unique constraint');
      if (mounted) {
        pcToast(
            context,
            dup
                ? l10n.t('report_error_duplicate')
                : l10n.t('report_error_generic'),
            bg: ThixPolicy.danger);
      }
    }
  }

  // ── Édition / suppression / repost / masquer ──
  Future<void> _editPost(
      NetworkPost post, WidgetRef ref, AppLocalizations l10n) async {
    if (!_isAuthenticated || widget.currentProfileId != post.userId) return;
    final controller = TextEditingController(text: post.content);
    final newContent = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(children: [
          const Icon(Icons.edit_rounded, size: 20),
          const SizedBox(width: 8),
          Text(l10n.t('edit_title'),
              style: ThixPolicy.titleStyle.copyWith(fontSize: 15)),
        ]),
        content: TextField(
          controller: controller,
          maxLines: 6,
          autofocus: true,
          maxLength: PcConfig.maxSanitizedLength,
          keyboardType: TextInputType.multiline,
          decoration: InputDecoration(
            hintText: l10n.t('edit_hint'),
            filled: true,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: PcMono.accent, width: 1.5)),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l10n.t('edit_cancel'))),
          ElevatedButton(
            onPressed: () {
              final text = PcValidators.sanitize(controller.text.trim());
              if (text.isNotEmpty) Navigator.pop(dialogContext, text);
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: PcMono.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            child: Text(l10n.t('edit_save')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (newContent == null || newContent.isEmpty || !mounted) return;
    try {
      if (widget.onEdit != null) {
        widget.onEdit!();
      } else {
        await ref
            .read(networkServiceProvider)
            .updatePost(post.id, newContent)
            .timeout(PcConfig.networkTimeout);
      }
      if (mounted) {
        ref.read(postItemProvider.notifier).updateContent(newContent);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.t('edit_success'))));
      }
    } catch (_) {
      PcLog.error('editPost failed', {'postId': post.id});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(l10n.t('edit_error')),
            backgroundColor: ThixPolicy.danger));
      }
    }
  }

  Future<void> _deletePost(
      NetworkPost post, WidgetRef ref, AppLocalizations l10n) async {
    if (!_isAuthenticated || widget.currentProfileId != post.userId) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(children: [
          const Icon(Icons.warning_amber_rounded,
              color: ThixPolicy.danger, size: 20),
          const SizedBox(width: 8),
          Text(l10n.t('delete_title'),
              style: ThixPolicy.titleStyle
                  .copyWith(color: ThixPolicy.danger, fontSize: 15)),
        ]),
        content: Text(l10n.t('delete_confirm'),
            style: ThixPolicy.bodyStyle.copyWith(fontSize: 13)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: Text(l10n.t('delete_cancel'))),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: ThixPolicy.danger,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            child: Text(l10n.t('delete_confirm_btn')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      if (widget.onDelete != null) {
        widget.onDelete!();
      } else {
        await ref
            .read(networkServiceProvider)
            .deletePost(post.id)
            .timeout(PcConfig.networkTimeout);
      }
    } catch (_) {
      PcLog.error('deletePost failed', {'postId': post.id});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(l10n.t('delete_error')),
            backgroundColor: ThixPolicy.danger));
      }
    }
  }

  Future<void> _repost(
      NetworkPost post, WidgetRef ref, AppLocalizations l10n) async {
    if (_isReposting || !_isAuthenticated) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(l10n.t('repost_title'),
            style: ThixPolicy.titleStyle.copyWith(fontSize: 15)),
        content: TextField(
          controller: _quoteController,
          maxLines: 3,
          maxLength: PcConfig.maxRepostQuoteLength,
          decoration: InputDecoration(
            hintText: l10n.t('repost_hint'),
            filled: true,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: Text(l10n.t('repost_cancel'))),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: PcMono.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            child: Text(l10n.t('repost_submit')),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      _quoteController.clear();
      return;
    }
    if (!_throttleRepost()) return;
    setState(() => _isReposting = true);
    final quote = PcValidators.sanitize(_quoteController.text.trim(),
        maxLength: PcConfig.maxRepostQuoteLength);
    try {
      final created = await ref
          .read(networkServiceProvider)
          .repostPost(post.id, quote: quote.isEmpty ? null : quote)
          .timeout(PcConfig.networkTimeout);
      if (!mounted) return;
      ref.read(postItemProvider.notifier).incrementRepost();
      if (created != null) {
        ref.read(feedProvider.notifier).addPostOnTop(created);
      }
      // ✅ Animation de rotation
      _triggerRepostSpin();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(l10n.t('repost_success')),
          backgroundColor: ThixPolicy.success));
    } catch (_) {
      PcLog.error('repost failed', {'postId': post.id});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(l10n.t('repost_error')),
            backgroundColor: ThixPolicy.danger));
      }
    } finally {
      if (mounted) setState(() => _isReposting = false);
      _quoteController.clear();
    }
  }

  Future<void> _hidePost(NetworkPost post, AppLocalizations l10n) async {
    if (!_isAuthenticated) return;
    HapticFeedback.selectionClick();
    try {
      await ref
          .read(networkServiceProvider)
          .hidePost(post.id)
          .timeout(PcConfig.networkTimeout);
      if (mounted) {
        pcToast(context, l10n.t('post_hidden'));
        widget.onRefresh?.call();
      }
    } catch (_) {
      PcLog.error('hidePost failed', {'postId': post.id});
    }
  }

  void _registerImpression(String postId) {
    if (_impressionRegistered || !_isAuthenticated) return;
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;
    _impressionDebounce?.cancel();
    _impressionDebounce = Timer(PcConfig.impressionDebounce, () {
      if (_impressionRegistered || !mounted) return;
      _impressionRegistered = true;
      Supabase.instance.client
          .rpc('increment_post_impression', params: <String, dynamic>{
        'p_post_id': postId,
        'p_user_id': uid
      }).catchError((e) {
        PcLog.error('impression rpc failed', {'postId': postId});
        _impressionRegistered = false;
      });
    });
  }

  // ── Réactions (appui long sur ⚡) ──
  Future<void> _showReactions(WidgetRef ref) async {
    if (!_isAuthenticated) return;
    HapticFeedback.mediumImpact();
    Rect anchor = Rect.zero;
    final box = _likeKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.attached) {
      anchor = box.localToGlobal(Offset.zero) & box.size;
    }
    final code = await PcReactionPicker.show(context, anchor);
    if (code == null || !mounted) return;
    await ref.read(postItemProvider.notifier).react(code);
  }

  // ── Stats ──
  int _impressionsOf(NetworkPost post) => post.views ?? 0;

  void _showStats(NetworkPost post, AppLocalizations l10n) {
    final rows = <MapEntry<String, int>>[
      MapEntry(pcTr(l10n, 'post_stats_impressions', 'Impressions'),
          _impressionsOf(post)),
      MapEntry(pcTr(l10n, 'post_stats_likes', "J'aime"), post.likesCount),
      MapEntry(pcTr(l10n, 'post_stats_comments', 'Commentaires'),
          post.commentsCount),
      MapEntry(pcTr(l10n, 'post_stats_reposts', 'Republications'),
          post.repostsCount),
    ];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
        decoration: BoxDecoration(
            color: PcTheme.card(ctx),
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(22))),
        child: SafeArea(
          top: false,
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                    child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                            color: PcTheme.line(ctx),
                            borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 14),
                Text(
                    pcTr(l10n, 'post_stats_title', 'Statistiques du post'),
                    style: ThixPolicy.titleStyle.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: PcTheme.text(ctx))),
                const SizedBox(height: 4),
                Text(pcFullDate(post.createdAt),
                    style: ThixPolicy.captionStyle
                        .copyWith(color: PcTheme.text2(ctx))),
                const SizedBox(height: 12),
                for (final r in rows)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(children: [
                      Expanded(
                          child: Text(r.key,
                              style: ThixPolicy.bodyStyle.copyWith(
                                  color: PcTheme.text(ctx), fontSize: 13.5))),
                      Text('${r.value}',
                          style: ThixPolicy.titleStyle.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: PcTheme.text(ctx))),
                    ]),
                  ),
              ]),
        ),
      ),
    );
  }

  Future<void> _showPostMenu(NetworkPost post, bool isOwner,
      bool isCurrentUserFree, WidgetRef ref, AppLocalizations l10n) async {
    HapticFeedback.selectionClick();
    final text = pcPlainText(post.content);
    final images = (post.imageUrls).where(PcValidators.isValidUrl).toList();
    final videos = (post.videoUrls).where(PcValidators.isValidUrl).toList();
    final canCopyId = PcValidators.isValidId(post.id);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) {
        final tc = PcTheme.text(sheetCtx);
        Widget tile(IconData icon, String label, VoidCallback onTap,
            {Color? color}) {
          return ListTile(
            dense: true,
            leading: Icon(icon, color: color ?? tc, size: 20),
            title: Text(label,
                style: ThixPolicy.bodyStyle.copyWith(
                    color: color ?? tc,
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5)),
            onTap: () {
              Navigator.pop(sheetCtx);
              onTap();
            },
          );
        }

        return Container(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetCtx).size.height * 0.82),
          decoration: BoxDecoration(
              color: PcTheme.card(sheetCtx),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(22))),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(top: 10, bottom: 12),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                      color: PcTheme.line(sheetCtx),
                      borderRadius: BorderRadius.circular(2)),
                ),
                if (!isOwner)
                  tile(
                      Icons.person_outline_rounded,
                      pcTr(l10n, 'post_view_profile', 'Voir le profil'),
                      () => _openProfile(post.userId)),
                if (text.isNotEmpty)
                  tile(
                      Icons.copy_rounded,
                      pcTr(l10n, 'post_copy_text', 'Copier le texte'),
                      () => pcCopy(context, text,
                          pcTr(l10n, 'post_text_copied', 'Texte copié'))),
                if (canCopyId)
                  tile(
                      Icons.link_rounded,
                      pcTr(l10n, 'post_copy_link', 'Copier le lien'),
                      () => pcCopy(context, pcPostLink(post.id),
                          pcTr(l10n, 'post_link_copied', 'Lien copié'))),
                tile(Icons.send_outlined, l10n.t('post_share'),
                    () => _sharePost(post)),
                tile(
                  post.isSaved
                      ? Icons.bookmark_remove_outlined
                      : Icons.bookmark_add_outlined,
                  post.isSaved
                      ? pcTr(l10n, 'post_unsave_menu',
                          'Retiré des enregistrements')
                      : pcTr(l10n, 'post_save_menu', 'Enregistrer'),
                  () => _toggleSaveUi(post, ref, l10n),
                ),
                if (images.length == 1)
                  tile(
                      Icons.download_rounded,
                      pcTr(l10n, 'post_download_photo',
                          'Télécharger la photo'),
                      () => pcDownloadMedia(context, images.first)),
                if (images.length > 1)
                  tile(
                      Icons.collections_rounded,
                      '${pcTr(l10n, 'post_view_photos', 'Voir et télécharger les photos')} (${images.length})',
                      () => _openGallery(0, images)),
                if (videos.isNotEmpty)
                  tile(
                      Icons.download_rounded,
                      pcTr(l10n, 'post_download_video',
                          'Télécharger la vidéo'),
                      () => pcDownloadMedia(context, videos.first)),
                const Divider(height: 8),
                if (isOwner) ...[
                  // ✅ NOUVEAU — Modifier les photos/vidéos
                  if (images.isNotEmpty || videos.isNotEmpty)
                    tile(
                        Icons.photo_library_outlined,
                        pcTr(l10n, 'post_edit_media',
                            'Modifier les photos'),
                        () => _editImages(post, ref, l10n)),
                  tile(
                    post.isPinned
                        ? Icons.push_pin_rounded
                        : Icons.push_pin_outlined,
                    post.isPinned
                        ? pcTr(l10n, 'post_unpin_menu',
                            'Désépingler du profil')
                        : pcTr(l10n, 'post_pin_menu',
                            'Épingler sur le profil'),
                    () => _togglePin(post, ref, l10n),
                  ),
                  tile(
                      Icons.insights_rounded,
                      pcTr(l10n, 'post_stats_menu', 'Voir les statistiques'),
                      () => _showStats(post, l10n)),
                  if (!isCurrentUserFree)
                    tile(Icons.edit_outlined, l10n.t('post_edit'),
                        () => _editPost(post, ref, l10n)),
                  tile(Icons.delete_outline_rounded, l10n.t('post_delete'),
                      () => _deletePost(post, ref, l10n),
                      color: ThixPolicy.danger),
                ] else ...[
                  tile(Icons.visibility_off_outlined, l10n.t('post_hide'),
                      () => _hidePost(post, l10n)),
                  tile(Icons.flag_outlined, l10n.t('post_report'),
                      () => _showReportDialog(post, l10n),
                      color: ThixPolicy.danger),
                ],
              ]),
            ),
          ),
        );
      },
    );
  }

  void _toggleSaveUi(NetworkPost post, WidgetRef ref, AppLocalizations l10n) {
    if (!_isAuthenticated) return;
    HapticFeedback.selectionClick();
    final was = post.isSaved;
    ref.read(postItemProvider.notifier).toggleSave();
    widget.onSave?.call();
    // ✅ Animation bounce
    _triggerSaveBounce();
    pcToast(
        context,
        was
            ? pcTr(l10n, 'post_save_removed', 'Retiré des enregistrements')
            : pcTr(l10n, 'post_save_done', 'Enregistré'),
        seconds: 1);
  }

  // ── Badge épinglé ──
  Widget _buildPinnedBadge(AppLocalizations l10n) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: PcMono.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: PcMono.accent.withValues(alpha: 0.35)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.push_pin_rounded, size: 11, color: PcMono.accent),
        const SizedBox(width: 5),
        Text(l10n.t('post_pinned_label'),
            style: ThixPolicy.captionStyle.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: PcMono.accentDeep,
                letterSpacing: 0.3)),
      ]),
    );
  }

  // ── Header compact (avatar 40, follow vert) ──
  Widget _buildHeader(
    NetworkPost post,
    bool isOwner,
    bool isFollowing,
    bool isCertified,
    CertificationTier? tier,
    CertificationStatus? status,
    bool isLegacyVerified,
    bool isCurrentUserFree,
    WidgetRef ref,
    AppLocalizations l10n,
  ) {
    final authorName =
        PcValidators.sanitizeLine(post.authorName, maxLength: 100);
    final avatar = pcSafeImageUrl(post.authorAvatar);
    return Row(children: [
      Semantics(
        button: true,
        label: l10n.t('post_open_profile', args: [authorName]),
        child: GestureDetector(
          onTap: () => _openProfile(post.userId),
          child: Stack(clipBehavior: Clip.none, children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: PcTheme.line(context), width: 1),
                color: PcTheme.soft(context),
              ),
              child: ClipOval(
                child: avatar != null
                    ? CachedNetworkImage(
                        imageUrl: avatar, fit: BoxFit.cover, memCacheWidth: 160)
                    : Icon(Icons.person_rounded,
                        size: 18, color: PcTheme.text2(context)),
              ),
            ),
            if (!isOwner && !isFollowing)
              Positioned(
                bottom: -2,
                right: -2,
                child: Semantics(
                  button: true,
                  label: l10n.t('post_follow'),
                  child: GestureDetector(
                    onTap: () async {
                      if (_followBusy ||
                          !_throttleFollow() ||
                          !_isAuthenticated) return;
                      setState(() {
                        _followBusy = true;
                        _isFollowingLocal = true;
                      });
                      HapticFeedback.selectionClick();
                      try {
                        await ref
                            .read(networkServiceProvider)
                            .followUser(post.userId)
                            .timeout(PcConfig.networkTimeout);
                        if (!mounted) return;
                        ref.invalidate(followStatusProvider(post.userId));
                        ref.invalidate(userProfileProvider(post.userId));
                        widget.onFollow?.call();
                      } catch (_) {
                        PcLog.error('followUser failed',
                            {'userId': post.userId});
                        if (mounted) {
                          setState(() => _isFollowingLocal = false);
                        }
                      } finally {
                        if (mounted) {
                          setState(() => _followBusy = false);
                        }
                      }
                    },
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: PcMono.accent,
                        border:
                            Border.all(color: PcTheme.card(context), width: 2),
                      ),
                      child: const Icon(Icons.add_rounded,
                          size: 12, color: Colors.white),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _openProfile(post.userId),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Flexible(
                    child: Text(
                      authorName,
                      style: ThixPolicy.titleStyle.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: PcTheme.text(context),
                          letterSpacing: -0.2),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isCertified)
                    CertificationNameBadge(
                        tier: tier,
                        status: status,
                        showLabel: false,
                        iconSize: 14,
                        padding: const EdgeInsets.only(left: 6))
                  else if (isLegacyVerified)
                    const Padding(
                        padding: EdgeInsets.only(left: 6),
                        child: Icon(Icons.verified_rounded,
                            color: PcMono.accent, size: 14)),
                ]),
                const SizedBox(height: 2),
                GestureDetector(
                  onLongPress: () =>
                      pcToast(context, pcFullDate(post.createdAt), seconds: 2),
                  child: Text(pcTimeAgo(context, post.createdAt),
                      style: ThixPolicy.captionStyle.copyWith(
                          fontSize: 10.5,
                          color: PcTheme.text2(context),
                          fontWeight: FontWeight.w600)),
                ),
              ]),
        ),
      ),
      IconButton(
        tooltip: pcTr(l10n, 'post_more_options', "Plus d'options"),
        onPressed: () =>
            _showPostMenu(post, isOwner, isCurrentUserFree, ref, l10n),
        icon: Icon(Icons.more_horiz_rounded,
            color: PcTheme.text2(context), size: 20),
        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        padding: EdgeInsets.zero,
      ),
    ]);
  }

  // ── Barre d'actions (animations sur like/repost/bookmark) ──
  Widget _buildActionRow(NetworkPost post, bool isLiked, bool isOwner,
      WidgetRef ref, AppLocalizations l10n) {
    final emoji =
        isLiked ? pcReactionEmoji(PcCache.instance.myReactions[post.id]) : null;
    final grey = PcTheme.text2(context);
    final impressions = _impressionsOf(post);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        PcActionBtn(
          key: _likeKey,
          icon: isLiked ? Icons.bolt_rounded : Icons.bolt_outlined,
          iconWidget: PcPop(
            active: isLiked,
            child: emoji != null
                ? Text(emoji, style: const TextStyle(fontSize: 18, height: 1.1))
                : Icon(
                    isLiked ? Icons.bolt_rounded : Icons.bolt_outlined,
                    size: 20,
                    color: isLiked ? PcMono.accent : grey),
          ),
          labelWidget: PcAnimatedCount(
              count: post.likesCount,
              color: isLiked ? PcMono.accentDeep : grey),
          color: isLiked ? PcMono.accentDeep : grey,
          onTap: () {
            if (!_isAuthenticated) return;
            HapticFeedback.selectionClick();
            ref.read(postItemProvider.notifier).toggleLike();
          },
          onLongPress: () => _showReactions(ref),
          semanticsLabel:
              isLiked ? l10n.t('post_unlike') : l10n.t('post_like'),
        ),
        PcActionBtn(
          icon: Icons.chat_bubble_outline_rounded,
          labelWidget:
              PcAnimatedCount(count: post.commentsCount, color: grey),
          color: grey,
          onTap: () => _openComments(post.id),
          semanticsLabel: l10n.t('post_comments'),
        ),
        // ✅ Repost avec rotation
        PcActionBtn(
          icon: Icons.repeat_rounded,
          iconWidget: AnimatedRotation(
            turns: _repostSpinning ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
            child: Icon(
              Icons.repeat_rounded,
              size: 20,
              color: post.isReposted ? PcMono.accent : grey,
            ),
          ),
          labelWidget: PcAnimatedCount(
              count: post.repostsCount,
              color: post.isReposted ? PcMono.accent : grey),
          color: post.isReposted ? PcMono.accent : grey,
          onTap: () => _repost(post, ref, l10n),
          semanticsLabel: l10n.t('post_repost'),
        ),
        PcActionBtn(
          icon: Icons.bar_chart_rounded,
          labelWidget: PcAnimatedCount(count: impressions, color: grey),
          color: grey,
          onTap: () {
            HapticFeedback.selectionClick();
            if (isOwner) {
              _showStats(post, l10n);
            } else {
              pcToast(context, l10n.t('post_impressions', args: ['$impressions']));
            }
          },
          semanticsLabel: l10n.t('post_impressions_label'),
        ),
        PcActionBtn(
          icon: Icons.send_outlined,
          label: '',
          color: grey,
          onTap: widget.onShare ?? () => _sharePost(post),
          semanticsLabel: l10n.t('post_share'),
        ),
        // ✅ Bookmark avec bounce
        PcActionBtn(
          icon: post.isSaved
              ? Icons.bookmark_rounded
              : Icons.bookmark_border_rounded,
          iconWidget: AnimatedScale(
            scale: _saveBounce ? 1.35 : 1.0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            child: Icon(
              post.isSaved
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              size: 20,
              color: post.isSaved ? PcMono.accentDeep : grey,
            ),
          ),
          label: '',
          color: post.isSaved ? PcMono.accentDeep : grey,
          onTap: () => _toggleSaveUi(post, ref, l10n),
          semanticsLabel:
              post.isSaved ? l10n.t('post_unsave') : l10n.t('post_save'),
        ),
      ],
    );
  }

  // ── BUILD ──
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ProviderScope(
      overrides: _overrides,
      child: Consumer(
        builder: (context, ref, _) {
          _innerRef = ref;
          final post = ref.watch(postItemProvider);
          final isOwner = widget.currentProfileId == post.userId;
          final authorProfile =
              ref.watch(userProfileProvider(post.userId)).valueOrNull;
          CertificationTier? tier;
          CertificationStatus? status;
          var isCertified = false;
          var isLegacyVerified = false;
          if (authorProfile != null) {
            tier = CertificationTierX.parse(
                authorProfile['certification_tier']);
            status = CertificationStatusX.parse(
                authorProfile['certification_status']);
            isCertified = status == CertificationStatus.approved ||
                status == CertificationStatus.generated;
            isLegacyVerified = authorProfile['is_verified'] == true;
          }
          final currentUserProfile =
              ref.watch(userProfileProvider(widget.currentProfileId)).valueOrNull;
          var isCurrentUserFree = true;
          if (currentUserProfile != null) {
            final t = (currentUserProfile['certification_tier']
                        ?.toString()
                        .toLowerCase()) ??
                'gratuit';
            isCurrentUserFree = t == 'gratuit' || t == 'none';
          }
          final isFollowingDB =
              ref.watch(followStatusProvider(post.userId)).valueOrNull;
          final isFollowing = isFollowingDB ?? _isFollowingLocal;
          final showContent =
              post.content.isNotEmpty && !pcIsGhostRepost(post);

          // ✅ Utilise les overrides locaux si présents
          final imageUrls = _localImageUrls ?? post.imageUrls;
          final videoUrls = _localVideoUrls ?? post.videoUrls;
          final hasImagesLocal = imageUrls.isNotEmpty;
          final hasVideosLocal = videoUrls.isNotEmpty;

          final card = Container(
            color: PcTheme.card(context),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.onTap ?? () => _openComments(post.id),
                onLongPress: () => _showPostMenu(
                    post, isOwner, isCurrentUserFree, ref, l10n),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                  child: Stack(children: [
                    GestureDetector(
                      onDoubleTap: () => _doubleTapLike(post, ref),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (post.isPinned) _buildPinnedBadge(l10n),
                            _buildPostBadge(post, l10n),
                            _buildHeader(
                                post,
                                isOwner,
                                isFollowing,
                                isCertified,
                                tier,
                                status,
                                isLegacyVerified,
                                isCurrentUserFree,
                                ref,
                                l10n),
                            if (post.isRepostCard)
                              Padding(
                                padding:
                                    const EdgeInsets.only(top: 8, bottom: 4),
                                child: Row(children: [
                                  Icon(Icons.repeat_rounded,
                                      size: 13,
                                      color: PcTheme.text2(context)),
                                  const SizedBox(width: 6),
                                  Text(l10n.t('reposted_label'),
                                      style: ThixPolicy.captionStyle.copyWith(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: PcTheme.text2(context))),
                                ]),
                              ),
                            const SizedBox(height: 8),
                            if (showContent) _buildPostContent(post, l10n),
                            if (post.isRepostCard &&
                                PcValidators.isValidId(post.repostOfId)) ...[
                              const SizedBox(height: 8),
                              PcOriginalPostEmbed(postId: post.repostOfId!),
                            ],
                            if (!post.isRepostCard &&
                                (hasImagesLocal || hasVideosLocal)) ...[
                              const SizedBox(height: 8),
                              RepaintBoundary(
                                  child: _buildMedia(
                                      [...imageUrls, ...videoUrls], l10n)),
                            ],
                            if (post.hasAudio && post.audioUrls.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              RepaintBoundary(
                                  child: PcAudioPlayer(
                                      audioUrl: post.audioUrls.first,
                                      duration: post.audioDurationSeconds)),
                            ],
                            if (post.postType == PostType.poll &&
                                PcValidators.isValidPollData(post.pollData)) ...[
                              const SizedBox(height: 8),
                              _buildPollWidget(post, l10n),
                            ] else if (post.postType == PostType.challenge) ...[
                              const SizedBox(height: 8),
                              _buildChallengeWidget(post, l10n),
                            ],
                            const SizedBox(height: 8),
                            if (post.likesCount > 0)
                              PcLikersStack(
                                  count: post.likesCount,
                                  postId: post.id,
                                  isLikedByMe: post.isLiked,
                                  l10n: l10n),
                            _buildActionRow(
                                post, post.isLiked, isOwner, ref, l10n),
                          ]),
                    ),
                    // Burst ❤️ vert
                    if (_loveBurst)
                      Positioned.fill(
                        child: Center(
                          child: IgnorePointer(
                            child: PcPop(
                              active: _loveBurst,
                              child: Icon(
                                Icons.favorite_rounded,
                                size: 84,
                                color: PcMono.accent.withValues(alpha: 0.92),
                                shadows: [
                                  Shadow(
                                      color: Colors.black.withValues(alpha: 0.25),
                                      blurRadius: 18,
                                      offset: const Offset(0, 4)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ]),
                ),
              ),
            ),
          );

          return RepaintBoundary(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.isFirst) const PcSpaceLiveBandHost(),
                card,
              ],
            ),
          );
        },
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// ✅ NOUVEAU — Éditeur d'images (bottom sheet)
// ════════════════════════════════════════════════════════════════════════════
class _ImageEditorSheet extends StatefulWidget {
  final List<String> initialUrls;
  const _ImageEditorSheet({required this.initialUrls});
  @override
  State<_ImageEditorSheet> createState() => _ImageEditorSheetState();
}

class _ImageEditorSheetState extends State<_ImageEditorSheet> {
  late List<String> _urls;

  @override
  void initState() {
    super.initState();
    _urls = [...widget.initialUrls];
  }

  Future<void> _addUrl() async {
    final ctrl = TextEditingController();
    final url = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(children: [
          Icon(Icons.add_photo_alternate_outlined, size: 20),
          SizedBox(width: 8),
          Text('Ajouter une photo', style: TextStyle(fontSize: 15)),
        ]),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            labelText: "URL de l'image",
            hintText: 'https://...',
            filled: true,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: PcMono.accent, width: 1.5)),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d),
              child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: PcMono.accent, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(d, ctrl.text.trim()),
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (url != null && url.isNotEmpty && PcValidators.isValidUrl(url)) {
      setState(() => _urls.add(url));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.82),
      decoration: BoxDecoration(
        color: PcTheme.card(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(top: 10, bottom: 12),
              decoration: BoxDecoration(
                  color: PcTheme.line(context),
                  borderRadius: BorderRadius.circular(2)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(children: [
                const Icon(Icons.photo_library_outlined,
                    color: PcMono.accent, size: 20),
                const SizedBox(width: 8),
                Text('Modifier les photos',
                    style: ThixPolicy.titleStyle.copyWith(
                        fontWeight: FontWeight.bold,
                        color: PcTheme.text(context))),
                const Spacer(),
                Text('${_urls.length}',
                    style: ThixPolicy.captionStyle.copyWith(
                        color: PcTheme.text2(context),
                        fontWeight: FontWeight.w700)),
              ]),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: _urls.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.image_not_supported_outlined,
                              size: 44,
                              color: PcTheme.text2(context)
                                  .withValues(alpha: 0.5)),
                          const SizedBox(height: 8),
                          Text('Aucune photo',
                              style: ThixPolicy.bodyStyle.copyWith(
                                  color: PcTheme.text2(context))),
                        ]),
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 1,
                      ),
                      itemCount: _urls.length,
                      itemBuilder: (c, i) => _buildTile(i),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _addUrl,
                    icon: const Icon(Icons.add_photo_alternate_outlined,
                        size: 18),
                    label: const Text('Ajouter'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: PcMono.accent,
                      side: BorderSide(
                          color: PcMono.accent.withValues(alpha: 0.4)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context, _urls),
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Enregistrer'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PcMono.accent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTile(int i) {
    final url = _urls[i];
    return Stack(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: CachedNetworkImage(
          imageUrl: url,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorWidget: (_, __, ___) => Container(
            color: PcTheme.soft(context),
            child: Icon(Icons.broken_image_outlined,
                color: PcTheme.text2(context)),
          ),
        ),
      ),
      Positioned(
        top: 4,
        right: 4,
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _urls.removeAt(i));
          },
          child: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: ThixPolicy.danger,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
          ),
        ),
      ),
    ]);
  }
}
