// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/widgets/fanzone_composer.dart
// ✍️ Compositeur de post (fil global OU espace) — Photo / Vidéo pour TOUS,
// actions de création (sondage, pronostic, défi…) injectées pour l'ADMIN seulement.
// ═══════════════════════════════════════════════════════════════════════════

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/fanzone_models.dart';
import '../providers/fanzone_provider.dart';
import 'afcon_ui_kit.dart';
import 'fanzone_media_picker.dart';
import 'fanzone_strings.dart';

class FanComposerAction {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const FanComposerAction({required this.icon, required this.label, required this.color, required this.onTap});
}

class FanComposer extends ConsumerStatefulWidget {
  final String? zoneIso;
  final String? hint;
  final List<FanComposerAction> primary;
  final List<FanComposerAction> more;
  final bool canOfficial;

  const FanComposer({super.key, this.zoneIso, this.hint, this.primary = const [], this.more = const [], this.canOfficial = false});

  @override
  ConsumerState<FanComposer> createState() => FanComposerState();
}

class FanComposerState extends ConsumerState<FanComposer> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  String? _mediaUrl;
  FanMediaType _mediaType = FanMediaType.none;
  bool _official = false;

  void focus() => _focus.requestFocus();

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _pick(bool video) async {
    final m = await FanZoneMediaPicker.pick(context, video: video);
    if (m != null && mounted) setState(() { _mediaUrl = m.url; _mediaType = m.type; });
  }

  void _removeMedia() => setState(() { _mediaUrl = null; _mediaType = FanMediaType.none; });

  Future<void> _publish() async {
    final l = AfcLang.of(context);
    final text = _ctrl.text.trim();
    if (text.isEmpty && _mediaUrl == null) return fanSnack(context, l.f('write_or_media'), error: true);
    FocusScope.of(context).unfocus();
    final post = await ref.read(fanZoneProvider.notifier).createPost(FanPostDraft(text: text, mediaUrl: _mediaUrl, mediaType: _mediaType, zoneIso: widget.zoneIso, isOfficial: _official && widget.canOfficial));
    if (!mounted) return;
    if (post != null) {
      _ctrl.clear();
      _removeMedia();
      fanSnack(context, l.f('publish_success'));
    } else {
      fanSnack(context, ref.read(fanZoneProvider).errorMessage ?? l.f('error_generic'), error: true);
    }
  }

  Widget _chip(IconData icon, String label, Color color, VoidCallback onTap) {
    return Material(
      color: color.withOpacity(0.10),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withOpacity(0.35))),
          child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 14, color: color), const SizedBox(width: 5), Text(label, style: TextStyle(color: color, fontSize: 10.5, fontWeight: FontWeight.w800))]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final posting = ref.watch(fanZoneProvider.select((s) => s.isPosting));
    final me = ref.watch(afconAuthProvider);
    final hasMedia = _mediaUrl != null;

    return AfcGlass(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 19,
                backgroundColor: AfcColors.green.withOpacity(0.14),
                backgroundImage: me.avatarUrl != null ? CachedNetworkImageProvider(me.avatarUrl!) : null,
                child: me.avatarUrl == null ? Text(me.displayName.isEmpty ? '?' : me.displayName[0].toUpperCase(), style: const TextStyle(color: AfcColors.green, fontWeight: FontWeight.w900)) : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  focusNode: _focus,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 1000,
                  buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                  style: const TextStyle(color: AfcColors.text, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: widget.hint ?? l.f('composer_hint'),
                    hintStyle: const TextStyle(color: AfcColors.faint, fontSize: 12),
                    filled: true,
                    fillColor: AfcColors.green.withOpacity(0.05),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                ),
              ),
            ],
          ),
          if (hasMedia) ...[
            const SizedBox(height: 10),
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: _mediaType == FanMediaType.image
                        ? CachedNetworkImage(imageUrl: _mediaUrl!, fit: BoxFit.cover, filterQuality: FilterQuality.high, placeholder: (_, __) => Container(color: AfcColors.line))
                        : Container(color: AfcColors.greenDeep, child: const Center(child: Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 46))),
                  ),
                ),
                PositionedDirectional(
                  top: 6,
                  end: 6,
                  child: GestureDetector(onTap: _removeMedia, child: Container(padding: const EdgeInsets.all(6), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const Icon(Icons.close_rounded, size: 16, color: AfcColors.red))),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _chip(Icons.photo_library_rounded, l.f('btn_photo'), AfcColors.green, () => _pick(false)),
              _chip(Icons.videocam_rounded, l.f('btn_video'), AfcColors.cyan, () => _pick(true)),
              for (final a in widget.primary) _chip(a.icon, a.label, a.color, a.onTap),
              if (widget.more.isNotEmpty)
                PopupMenuButton<int>(
                  tooltip: l.f('btn_more'),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  onSelected: (i) => widget.more[i].onTap(),
                  itemBuilder: (_) => [for (var i = 0; i < widget.more.length; i++) PopupMenuItem(value: i, child: Row(children: [Icon(widget.more[i].icon, size: 18, color: widget.more[i].color), const SizedBox(width: 10), Text(widget.more[i].label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))]))],
                  child: IgnorePointer(child: _chip(Icons.more_horiz_rounded, l.f('btn_more'), AfcColors.muted, () {})),
                ),
              if (widget.canOfficial) FilterChip(label: Text(l.f('btn_official'), style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: _official ? Colors.white : AfcColors.green)), selected: _official, selectedColor: AfcColors.green, showCheckmark: false, backgroundColor: AfcColors.green.withOpacity(0.08), side: BorderSide.none, onSelected: (v) => setState(() => _official = v)),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton.icon(
              onPressed: posting ? null : _publish,
              style: FilledButton.styleFrom(backgroundColor: AfcColors.green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
              icon: posting ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send_rounded, size: 16),
              label: Text(posting ? l.f('posting') : l.f('btn_publish'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }
}
