// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/widgets/fanzone_post_card.dart
// 📰 Carte de post (fil) — avatar, hashtags, photo / vidéo lisible, like,
// commentaires intégrés, partage, suppression (auteur ou admin)
// ═══════════════════════════════════════════════════════════════════════════

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../models/fanzone_models.dart';
import '../providers/fanzone_provider.dart';
import 'afcon_ui_kit.dart';
import 'fanzone_strings.dart';

String fanCount(int n) => n >= 1000000 ? '${(n / 1000000).toStringAsFixed(1)}M' : (n >= 1000 ? '${(n / 1000).toStringAsFixed(1)}k' : '$n');

class FanAvatar extends StatelessWidget {
  final FanUser user;
  final double size;
  const FanAvatar({super.key, required this.user, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: AfcColors.green.withOpacity(0.14),
      backgroundImage: user.avatarUrl != null ? CachedNetworkImageProvider(user.avatarUrl!) : null,
      child: user.avatarUrl == null ? Text(user.initial, style: TextStyle(color: AfcColors.green, fontWeight: FontWeight.w900, fontSize: size * 0.4)) : null,
    );
  }
}

class FanPostCard extends ConsumerStatefulWidget {
  final FanPost post;
  const FanPostCard({super.key, required this.post});

  @override
  ConsumerState<FanPostCard> createState() => _FanPostCardState();
}

class _FanPostCardState extends ConsumerState<FanPostCard> {
  bool _showComments = false;
  bool _loadingComments = false;
  final _cmt = TextEditingController();

  @override
  void dispose() {
    _cmt.dispose();
    super.dispose();
  }

  Future<void> _toggleComments() async {
    setState(() => _showComments = !_showComments);
    if (_showComments) {
      setState(() => _loadingComments = true);
      await ref.read(fanZoneProvider.notifier).loadComments(widget.post.id);
      if (mounted) setState(() => _loadingComments = false);
    }
  }

  Future<void> _sendComment() async {
    final l = AfcLang.of(context);
    final text = _cmt.text.trim();
    if (text.isEmpty) return;
    _cmt.clear();
    final c = await ref.read(fanZoneProvider.notifier).addComment(postId: widget.post.id, text: text);
    if (c == null && mounted) fanSnack(context, ref.read(fanZoneProvider).errorMessage ?? l.f('need_login'), error: true);
  }

  Future<void> _delete() async {
    final l = AfcLang.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(l.f('delete_q'), style: const TextStyle(color: AfcColors.text, fontWeight: FontWeight.w900, fontSize: 15)),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.f('cancel'))), FilledButton(onPressed: () => Navigator.pop(ctx, true), style: FilledButton.styleFrom(backgroundColor: AfcColors.red), child: Text(l.f('delete')))],
      ),
    );
    if (ok == true) {
      final done = await ref.read(fanZoneProvider.notifier).deletePost(widget.post.id);
      if (done && mounted) fanSnack(context, l.f('post_deleted'));
    }
  }

  /// Texte avec #hashtags en vert.
  InlineSpan _richText(String text) {
    final spans = <InlineSpan>[];
    final re = RegExp(r'#[\p{L}\p{N}_]+', unicode: true);
    var last = 0;
    for (final m in re.allMatches(text)) {
      if (m.start > last) spans.add(TextSpan(text: text.substring(last, m.start)));
      spans.add(TextSpan(text: m.group(0), style: const TextStyle(color: AfcColors.green, fontWeight: FontWeight.w800)));
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return TextSpan(children: spans);
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final p = widget.post;
    final state = ref.watch(fanZoneProvider);
    final isAdmin = ref.watch(isAdminProvider);
    final canDelete = state.isMyPost(p) || isAdmin;
    final comments = state.commentsFor(p.id);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AfcGlass(
        radius: 22,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        border: p.isOfficial ? AfcColors.yellow : AfcColors.glassBorder,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                FanAvatar(user: p.author, size: 40),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(child: Text(p.author.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.text, fontSize: 13, fontWeight: FontWeight.w900))),
                          if (p.author.verified) const Padding(padding: EdgeInsetsDirectional.only(start: 3), child: Icon(Icons.verified_rounded, size: 14, color: AfcColors.green)),
                          if (p.isOfficial) Container(margin: const EdgeInsetsDirectional.only(start: 6), padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5), decoration: BoxDecoration(color: AfcColors.yellow, borderRadius: BorderRadius.circular(7)), child: Text(l.f('official_badge'), style: const TextStyle(color: AfcColors.greenDeep, fontSize: 7.5, fontWeight: FontWeight.w900))),
                        ],
                      ),
                      Text('${l.ago(p.createdAt)}${p.author.countryIso != null ? ' · ${fanFlag(p.author.countryIso)} ${p.author.countryIso!.toUpperCase()}' : ''}', style: const TextStyle(color: AfcColors.faint, fontSize: 10)),
                    ],
                  ),
                ),
                if (canDelete) PopupMenuButton<int>(icon: const Icon(Icons.more_horiz_rounded, color: AfcColors.faint), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), onSelected: (_) => _delete(), itemBuilder: (_) => [PopupMenuItem(value: 0, child: Row(children: [const Icon(Icons.delete_outline_rounded, color: AfcColors.red, size: 18), const SizedBox(width: 8), Text(l.f('delete'))]))]),
              ],
            ),
            if (p.text.trim().isNotEmpty) ...[
              const SizedBox(height: 9),
              Text.rich(_richText(p.text), style: const TextStyle(color: AfcColors.text, fontSize: 13, height: 1.4)),
            ],
            if (p.mediaUrl != null && p.mediaType == FanMediaType.image) ...[
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => showDialog(context: context, builder: (_) => Dialog(backgroundColor: Colors.transparent, insetPadding: const EdgeInsets.all(10), child: InteractiveViewer(child: CachedNetworkImage(imageUrl: p.mediaUrl!, fit: BoxFit.contain, filterQuality: FilterQuality.high)))),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AspectRatio(aspectRatio: 16 / 10, child: CachedNetworkImage(imageUrl: p.mediaUrl!, fit: BoxFit.cover, filterQuality: FilterQuality.high, placeholder: (_, __) => Container(color: AfcColors.line), errorWidget: (_, __, ___) => Container(color: AfcColors.line, child: const Icon(Icons.broken_image_rounded, color: AfcColors.faint)))),
                ),
              ),
            ],
            if (p.mediaUrl != null && p.mediaType == FanMediaType.video) ...[const SizedBox(height: 10), _InlineVideo(url: p.mediaUrl!)],
            const SizedBox(height: 6),
            Row(
              children: [
                _Action(icon: p.likedByMe ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: p.likedByMe ? AfcColors.red : AfcColors.muted, label: fanCount(p.likes), onTap: () { HapticFeedback.selectionClick(); ref.read(fanZoneProvider.notifier).toggleLikePost(p.id); }),
                const SizedBox(width: 4),
                _Action(icon: Icons.chat_bubble_outline_rounded, color: _showComments ? AfcColors.green : AfcColors.muted, label: fanCount(p.comments), onTap: _toggleComments),
                const Spacer(),
                _Action(icon: Icons.ios_share_rounded, color: AfcColors.muted, label: l.f('share'), onTap: () => Share.share('${p.text}\n${p.mediaUrl ?? ''}'.trim())),
              ],
            ),
            if (_showComments) ...[
              const Divider(height: 14, color: AfcColors.line),
              if (_loadingComments)
                const Padding(padding: EdgeInsets.all(10), child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AfcColors.green))))
              else if (comments.isEmpty)
                Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(l.f('no_comments'), style: const TextStyle(color: AfcColors.faint, fontSize: 11)))
              else
                for (final c in comments)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FanAvatar(user: c.author, size: 26),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                            decoration: BoxDecoration(color: AfcColors.green.withOpacity(0.06), borderRadius: BorderRadius.circular(12)),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Flexible(child: Text(c.author.name, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.text, fontSize: 11, fontWeight: FontWeight.w800))), const SizedBox(width: 6), Text(l.ago(c.createdAt), style: const TextStyle(color: AfcColors.faint, fontSize: 9))]), const SizedBox(height: 2), Text(c.text, style: const TextStyle(color: AfcColors.text, fontSize: 12, height: 1.3))]),
                          ),
                        ),
                      ],
                    ),
                  ),
              Row(
                children: [
                  Expanded(child: TextField(controller: _cmt, style: const TextStyle(fontSize: 12.5), decoration: InputDecoration(isDense: true, hintText: l.f('comment_hint'), hintStyle: const TextStyle(color: AfcColors.faint, fontSize: 12), filled: true, fillColor: AfcColors.green.withOpacity(0.05), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none)), onSubmitted: (_) => _sendComment())),
                  IconButton(onPressed: _sendComment, icon: const Icon(Icons.send_rounded, color: AfcColors.green, size: 20)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;
  const _Action({required this.icon, required this.color, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 19, color: color), const SizedBox(width: 5), Text(label, style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w800))])),
    );
  }
}

class _InlineVideo extends StatefulWidget {
  final String url;
  const _InlineVideo({required this.url});

  @override
  State<_InlineVideo> createState() => _InlineVideoState();
}

class _InlineVideoState extends State<_InlineVideo> {
  VideoPlayerController? _c;
  bool _loading = false;

  Future<void> _start() async {
    setState(() => _loading = true);
    final c = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    try {
      await c.initialize();
      await c.setLooping(true);
      await c.play();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() { _c = c; _loading = false; });
    } catch (_) {
      await c.dispose();
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: Container(
          color: AfcColors.greenDeep,
          child: c == null
              ? GestureDetector(onTap: _loading ? null : _start, child: Center(child: _loading ? const CircularProgressIndicator(color: Colors.white) : const Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 54)))
              : GestureDetector(
                  onTap: () => setState(() => c.value.isPlaying ? c.pause() : c.play()),
                  child: Stack(alignment: Alignment.center, children: [Center(child: AspectRatio(aspectRatio: c.value.aspectRatio, child: VideoPlayer(c))), if (!c.value.isPlaying) const Icon(Icons.play_circle_fill_rounded, color: Colors.white70, size: 54)]),
                ),
        ),
      ),
    );
  }
}
