// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/widgets/fanzone_post_card.dart
// 📰 CARTE POST FAN ZONE — like · commenter · supprimer (auteur/admin)  (✴️ CORRIGÉ)
// ─ Zéro mock · données réelles via fanZoneProvider
// ─ author.initial (pas de package:characters) · suppression via isMyPost/isAdmin
// ─ 5 langues (EN·FR·SW·PT·AR) : temps relatif + dialog traduits (plus de FR en dur)
// ─ didUpdateWidget : reset des commentaires quand le post change (liste sans Key)
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/fanzone_models.dart';
import '../providers/fanzone_provider.dart';

const _kGreen = Color(0xFF006B3F);
const _kGreenDeep = Color(0xFF0B4D33);
const _kYellow = Color(0xFFFFD500);
const _kRed = Color(0xFFE5322D);
const _kText = Color(0xFF0B3B2B);
const _kMuted = Color(0xFF4A6A5C);
const _kFaint = Color(0xFF8AA196);
const _kLine = Color(0x1F006B3F);

class FanPostCard extends ConsumerStatefulWidget {
  const FanPostCard({super.key, required this.post, this.onZoneTap});
  final FanPost post;
  final void Function(String iso)? onZoneTap;

  @override
  ConsumerState<FanPostCard> createState() => _FanPostCardState();
}

class _FanPostCardState extends ConsumerState<FanPostCard> {
  bool _showComments = false;
  List<FanComment>? _comments;
  bool _loadingComments = false;

  // ✴️ FIX #5 — quand la liste des posts se réordonne (nouveau post en tête),
  // Flutter réutilise ce State par position SANS Key : on doit réinitialiser
  // l'état local des commentaires si le post change, sinon les commentaires
  // de l'ancien post s'affichent sur le nouveau.
  @override
  void didUpdateWidget(covariant FanPostCard old) {
    super.didUpdateWidget(old);
    if (old.post.id != widget.post.id) {
      _showComments = false;
      _comments = null;
      _loadingComments = false;
    }
  }

  Future<void> _toggleComments() async {
    final next = !_showComments;
    setState(() => _showComments = next);
    if (next && _comments == null) {
      setState(() => _loadingComments = true);
      final list =
          await ref.read(fanZoneProvider.notifier).loadComments(widget.post.id);
      if (!mounted) return;
      setState(() {
        _comments = list;
        _loadingComments = false;
      });
    }
  }

  Future<void> _addComment(String text) async {
    final t = text.trim();
    if (t.isEmpty) return;
    // ✴️ FIX #1 — fanzoneProviderCompat n'existe pas → fanZoneProvider
    final c = await ref.read(fanZoneProvider.notifier).addComment(
          postId: widget.post.id,
          text: t,
        );
    if (c != null && mounted) {
      setState(() => _comments = [...?_comments, c]);
    }
  }

  Future<void> _delete() async {
    // ✴️ FIX #3 — dialog traduit (plus de français en dur)
    final l = _FL.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.t('delete_confirm_title')),
        content: Text(l.t('delete_confirm_body')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.t('confirm'),
                style: const TextStyle(color: _kRed)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      // ✴️ FIX #5 — guard mounted avant d'utiliser ref après un await
      await ref.read(fanZoneProvider.notifier).deletePost(widget.post.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.post;
    final state = ref.watch(fanZoneProvider);
    final canDelete = state.isMyPost(p) || state.isAdmin;
    final l = _FL.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kLine),
        boxShadow: [
          BoxShadow(
            color: _kGreen.withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── En-tête auteur ──
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
            child: Row(
              children: [
                _Avatar(user: p.author),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(p.author.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: _kText,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13)),
                          ),
                          if (p.author.verified) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.verified_rounded,
                                size: 13, color: _kGreen),
                          ],
                        ],
                      ),
                      Row(
                        children: [
                          // ✴️ FIX #2 — temps relatif traduit (plus de FR en dur)
                          Text(_relTime(l, p.createdAt),
                              style: const TextStyle(
                                  color: _kFaint, fontSize: 10)),
                          if (p.zoneIso != null && p.zoneIso!.isNotEmpty) ...[
                            const Text(' · ',
                                style: TextStyle(color: _kFaint, fontSize: 10)),
                            GestureDetector(
                              onTap: () => widget.onZoneTap?.call(p.zoneIso!),
                              child: Text('#${p.zoneIso!.toUpperCase()}',
                                  style: const TextStyle(
                                      color: _kGreen,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                if (p.isOfficial)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: _kYellow.withOpacity(0.22),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _kYellow.withOpacity(0.5)),
                    ),
                    child: Text(l.t('official_badge'),
                        style: const TextStyle(
                            color: _kGreenDeep,
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5)),
                  ),
                if (canDelete)
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_horiz_rounded,
                        size: 20, color: _kFaint),
                    onSelected: (v) => v == 'delete' ? _delete() : null,
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            const Icon(Icons.delete_outline_rounded,
                                size: 18, color: _kRed),
                            const SizedBox(width: 8),
                            Text(l.t('delete_post'),
                                style: const TextStyle(color: _kRed)),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          // ── Texte ──
          if (p.text.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: SelectableText(p.text,
                  style: const TextStyle(
                      color: _kText, fontSize: 13, height: 1.42)),
            ),
          // ── Hashtags ──
          if (p.hashtags.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
              child: Wrap(
                spacing: 8,
                runSpacing: 2,
                children: [
                  for (final h in p.hashtags)
                    Text('#$h',
                        style: const TextStyle(
                            color: _kGreen,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          // ── Média ──
          if (p.mediaType == FanMediaType.image && p.mediaUrl != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: CachedNetworkImage(
                    imageUrl: p.mediaUrl!,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                        color: _kLine.withOpacity(0.5),
                        child: const Center(
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: _kGreen))),
                    errorWidget: (_, __, ___) => Container(
                      color: _kLine.withOpacity(0.5),
                      child: const Icon(Icons.broken_image_rounded,
                          color: _kFaint),
                    ),
                  ),
                ),
              ),
            )
          else if (p.mediaType == FanMediaType.video && p.mediaUrl != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: GestureDetector(
                onTap: () => launchUrl(Uri.parse(p.mediaUrl!),
                    mode: LaunchMode.externalApplication),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [_kGreenDeep, _kGreen],
                            ),
                          ),
                        ),
                        const Center(
                          child: Icon(Icons.play_circle_fill_rounded,
                              color: Colors.white, size: 54),
                        ),
                        if (p.durationSec != null)
                          PositionedDirectional(
                            bottom: 8,
                            start: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.55),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                  '${(p.durationSec! ~/ 60)}:${(p.durationSec! % 60).toString().padLeft(2, '0')}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          // ── Actions ──
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
            child: Row(
              children: [
                _Action(
                  icon: p.likedByMe
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: p.likedByMe ? _kRed : _kMuted,
                  label: _fmt(p.likes),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    ref.read(fanZoneProvider.notifier).toggleLikePost(p.id);
                  },
                ),
                const SizedBox(width: 6),
                _Action(
                  icon: Icons.chat_bubble_outline_rounded,
                  color: _kMuted,
                  label: _fmt(p.comments),
                  onTap: _toggleComments,
                ),
                const SizedBox(width: 6),
                _Action(
                  icon: Icons.share_outlined,
                  color: _kMuted,
                  label: _fmt(p.shares),
                  onTap: () => _share(p),
                ),
              ],
            ),
          ),
          // ── Commentaires ──
          if (_showComments) ...[
            const Divider(height: 1, color: _kLine),
            if (_loadingComments)
              const Padding(
                padding: EdgeInsets.all(18),
                child: Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: _kGreen),
                  ),
                ),
              )
            else ...[
              if (_comments != null && _comments!.isNotEmpty)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView.builder(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                    itemCount: _comments!.length,
                    itemBuilder: (_, i) {
                      final c = _comments![i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Avatar(user: c.author, size: 26),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(c.author.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w800,
                                                color: _kText)),
                                      ),
                                      const SizedBox(width: 6),
                                      // ✴️ FIX #2 — temps relatif traduit
                                      Text(_relTime(l, c.createdAt),
                                          style: const TextStyle(
                                              fontSize: 9, color: _kFaint)),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(c.text,
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: _kText,
                                          height: 1.35)),
                                ],
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints.tightFor(
                                  width: 30, height: 30),
                              icon: Icon(
                                  c.likedByMe
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  size: 14,
                                  color: c.likedByMe ? _kRed : _kFaint),
                              onPressed: () => ref
                                  .read(fanZoneProvider.notifier)
                                  .toggleLikeComment(c.id, p.id),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                  child: Text(l.t('no_comments_yet'),
                      style: const TextStyle(color: _kFaint, fontSize: 11)),
                ),
              const Divider(height: 1, color: _kLine),
              _CommentInput(onSubmit: _addComment),
            ],
          ],
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Future<void> _share(FanPost p) async {
    // Partage best-effort : texte + hashtags (sans dépendance supplémentaire)
    try {
      final payload = [
        p.text,
        ...p.hashtags.map((h) => '#$h'),
      ].join(' ').trim();
      await Clipboard.setData(ClipboardData(text: payload));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_FL.of(context).t('copied')),
        duration: const Duration(seconds: 1),
      ));
    } catch (_) {}
  }

  // ✴️ FIX #2 — temps relatif multilingue (remplace l'ancien _relative FR en dur)
  static String _relTime(_FL l, DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return l.t('ago_now');
    if (diff.inMinutes < 60) {
      return l.t('ago_min', args: {'n': '${diff.inMinutes}'});
    }
    if (diff.inHours < 24) {
      return l.t('ago_h', args: {'n': '${diff.inHours}'});
    }
    return l.t('ago_d', args: {'n': '${diff.inDays}'});
  }

  static String _fmt(int n) {
    if (n < 1000) return '$n';
    if (n < 1000000) return '${(n / 1000).toStringAsFixed(1)}k';
    return '${(n / 1000000).toStringAsFixed(1)}M';
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.user, this.size = 38});
  final FanUser user;
  final double size;

  @override
  Widget build(BuildContext context) {
    final letter = Text(user.initial,
        style: TextStyle(
            color: _kGreen, fontWeight: FontWeight.w900, fontSize: size * 0.4));
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _kGreen.withOpacity(0.10),
        border: Border.all(color: _kGreen.withOpacity(0.22), width: 1.4),
      ),
      child: ClipOval(
        child: (user.avatarUrl != null && user.avatarUrl!.isNotEmpty)
            ? CachedNetworkImage(
                imageUrl: user.avatarUrl!,
                fit: BoxFit.cover,
                placeholder: (_, __) => Center(child: letter),
                errorWidget: (_, __, ___) => Center(child: letter),
              )
            : Center(child: letter),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

class _CommentInput extends StatefulWidget {
  const _CommentInput({required this.onSubmit});
  final ValueChanged<String> onSubmit;

  @override
  State<_CommentInput> createState() => _CommentInputState();
}

class _CommentInputState extends State<_CommentInput> {
  final _ctrl = TextEditingController();
  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _send() {
    final t = _ctrl.text.trim();
    if (t.isEmpty) return;
    widget.onSubmit(t);
    _ctrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _ctrl,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              maxLength: 500,
              buildCounter: (_,
                      {required currentLength,
                      required isFocused,
                      maxLength}) =>
                  null,
              decoration: InputDecoration(
                hintText: _FL.of(context).t('add_comment_hint'),
                hintStyle: const TextStyle(color: _kFaint, fontSize: 12),
                filled: true,
                fillColor: Colors.grey.shade50,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            icon: const Icon(Icons.send_rounded, color: _kGreen, size: 20),
            onPressed: _send,
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌍 TRADUCTIONS CARTES (5 langues · repli EN)
// ═══════════════════════════════════════════════════════════════════════════

class _FL {
  final String code;
  const _FL._(this.code);
  static const _supported = {'en', 'fr', 'sw', 'pt', 'ar'};
  factory _FL.of(BuildContext c) {
    final loc = Localizations.localeOf(c);
    return _FL._(
        _supported.contains(loc.languageCode) ? loc.languageCode : 'en');
  }
  bool get isRtl => code == 'ar';

  // ✴️ FIX #4 — support des args {n} (aligné sur la page)
  String t(String key, {Map<String, String> args = const {}}) {
    var v = _kFStrings[code]?[key] ?? _kFStrings['en']?[key] ?? key;
    args.forEach((k, val) => v = v.replaceAll('{$k}', val));
    return v;
  }
}

const Map<String, Map<String, String>> _kFStrings = {
  'en': {
    'official_badge': 'OFFICIAL',
    'delete_post': 'Delete',
    'delete_confirm_title': 'Delete this post?',
    'delete_confirm_body': 'This action is permanent.',
    'cancel': 'Cancel',
    'confirm': 'Delete',
    'no_comments_yet': 'No comments yet. Be the first!',
    'add_comment_hint': 'Add a comment…',
    'copied': 'Copied to clipboard',
    'ago_now': 'Just now',
    'ago_min': '{n} min ago',
    'ago_h': '{n} h ago',
    'ago_d': '{n} d ago',
  },
  'fr': {
    'official_badge': 'OFFICIEL',
    'delete_post': 'Supprimer',
    'delete_confirm_title': 'Supprimer ce post ?',
    'delete_confirm_body': 'Cette action est définitive.',
    'cancel': 'Annuler',
    'confirm': 'Supprimer',
    'no_comments_yet': 'Aucun commentaire. Soyez le premier !',
    'add_comment_hint': 'Ajouter un commentaire…',
    'copied': 'Copié dans le presse-papiers',
    'ago_now': 'À l\'instant',
    'ago_min': 'Il y a {n} min',
    'ago_h': 'Il y a {n} h',
    'ago_d': 'Il y a {n} j',
  },
  'sw': {
    'official_badge': 'RASMI',
    'delete_post': 'Futa',
    'delete_confirm_title': 'Futa chapisho hili?',
    'delete_confirm_body': 'Kitendo hiki ni cha mwisho.',
    'cancel': 'Ghairi',
    'confirm': 'Futa',
    'no_comments_yet': 'Hakuna maoni bado. Kuwa wa kwanza!',
    'add_comment_hint': 'Ongeza maoni…',
    'copied': 'Imenakiliwa',
    'ago_now': 'Sasa hivi',
    'ago_min': 'Dakika {n} zilizopita',
    'ago_h': 'Saa {n} zilizopita',
    'ago_d': 'Siku {n} zilizopita',
  },
  'pt': {
    'official_badge': 'OFICIAL',
    'delete_post': 'Eliminar',
    'delete_confirm_title': 'Eliminar esta publicação?',
    'delete_confirm_body': 'Esta ação é permanente.',
    'cancel': 'Cancelar',
    'confirm': 'Eliminar',
    'no_comments_yet': 'Sem comentários. Seja o primeiro!',
    'add_comment_hint': 'Adicionar comentário…',
    'copied': 'Copiado',
    'ago_now': 'Agora mesmo',
    'ago_min': 'Há {n} min',
    'ago_h': 'Há {n} h',
    'ago_d': 'Há {n} d',
  },
  'ar': {
    'official_badge': 'رسمي',
    'delete_post': 'حذف',
    'delete_confirm_title': 'حذف هذا المنشور؟',
    'delete_confirm_body': 'هذا الإجراء نهائي.',
    'cancel': 'إلغاء',
    'confirm': 'حذف',
    'no_comments_yet': 'لا توجد تعليقات بعد. كن الأول!',
    'add_comment_hint': 'أضف تعليقا…',
    'copied': 'تم النسخ',
    'ago_now': 'الآن',
    'ago_min': 'منذ {n} دقيقة',
    'ago_h': 'منذ {n} ساعة',
    'ago_d': 'منذ {n} يوم',
  },
};
