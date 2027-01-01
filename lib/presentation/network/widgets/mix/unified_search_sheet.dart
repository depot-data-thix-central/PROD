// lib/presentation/network/widgets/mix/unified_search_sheet.dart
// Recherche unifiée intelligente : profils, publications, Market, Info, Événements, Vidéos THIX Dia.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:thix_id/models/hub_mix_item.dart';
import 'package:thix_id/features/network/presentation/providers/hub_mix_providers.dart';
import '../../ent_kit.dart';
import 'mix_cards.dart';
import 'mix_quick_sheet.dart';

void showUnifiedSearchSheet(BuildContext context) {
  showModalBottomSheet(
    context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(ctx).height * 0.88,
        child: const MixSheetShell(child: _SearchBody()),
      ),
    ),
  );
}

class _SearchBody extends ConsumerStatefulWidget {
  const _SearchBody();
  @override
  ConsumerState<_SearchBody> createState() => _SearchBodyState();
}

class _SearchBodyState extends ConsumerState<_SearchBody> {
  final _ctrl = TextEditingController();
  Timer? _debounce;
  HubSearchResults? _results;
  bool _loading = false;
  String _type = 'all';

  @override
  void dispose() { _debounce?.cancel(); _ctrl.dispose(); super.dispose(); }

  void _onChanged(String q) {
    setState(() {}); // rafraîchit l'icône ✕ du champ
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 320), () => _run(q));
  }

  Future<void> _run(String q) async {
    if (q.trim().length < 2) { setState(() { _results = null; _loading = false; }); return; }
    setState(() => _loading = true);
    final r = await ref.read(hubMixServiceProvider).search(q);
    if (mounted) setState(() { _results = r; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final types = {'all': 'Tous', 'profiles': 'Profils', 'posts': 'Publications', 'market': 'Market', 'info': 'Infos', 'events': 'Événements', 'videos': 'Vidéos'};
    return Column(children: [
      const MixSheetHandle(),
      Padding(padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
        child: TextField(
          controller: _ctrl, autofocus: true, onChanged: _onChanged, onSubmitted: _run,
          style: TextStyle(fontSize: 13.5, color: Ent.textMain(context)),
          decoration: InputDecoration(
            hintText: 'Profils, formations, produits, vidéos…',
            hintStyle: TextStyle(fontSize: 12.5, color: Ent.textSecondary(context)),
            prefixIcon: const Icon(Icons.search_rounded, size: 19, color: Ent.green),
            suffixIcon: _ctrl.text.isEmpty ? null : IconButton(
              icon: const Icon(Icons.close_rounded, size: 17),
              onPressed: () { _ctrl.clear(); setState(() => _results = null); }),
            filled: true, fillColor: Ent.surface(context),
            contentPadding: const EdgeInsets.symmetric(vertical: 10),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(Ent.rPill), borderSide: BorderSide.none),
          ),
        )),
      SizedBox(height: 30, child: ListView(
        scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14),
        children: types.entries.map((e) {
          final active = _type == e.key;
          return Padding(padding: const EdgeInsets.only(right: 6),
            child: GestureDetector(
              onTap: () { HapticFeedback.selectionClick(); setState(() => _type = e.key); },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11), alignment: Alignment.center,
                decoration: BoxDecoration(color: active ? Ent.green : Ent.surface(context),
                  borderRadius: BorderRadius.circular(Ent.rPill),
                  border: Border.all(color: active ? Ent.green : Ent.hairline(context))),
                child: Text(e.value, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: active ? Colors.white : Ent.textSecondary(context))),
              ),
            ));
        }).toList(),
      )),
      const SizedBox(height: 6),
      Expanded(child: _buildResults(context)),
      Padding(padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
        child: TextButton.icon(
          onPressed: () { final router = GoRouter.of(context); Navigator.pop(context); router.push('/network/search'); },
          icon: const Icon(Icons.open_in_new_rounded, size: 14, color: Ent.green),
          label: const Text('Ouvrir la recherche complète', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Ent.green)),
        )),
    ]);
  }

  Widget _buildResults(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator(color: Ent.green, strokeWidth: 2.5));
    final r = _results;
    if (r == null) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.travel_explore_rounded, size: 34, color: Ent.zincLight),
        const SizedBox(height: 8),
        Text('Recherche unifiée THIX', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Ent.textSecondary(context))),
      ]));
    }
    if (r.isEmpty) return Center(child: Text('Aucun résultat', style: TextStyle(fontSize: 12.5, color: Ent.textSecondary(context))));
    final children = <Widget>[];
    void section(String title, List<Widget> tiles) {
      if (tiles.isEmpty) return;
      children.add(Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
        child: Text(title, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Ent.textSecondary(context), letterSpacing: 0.6))));
      children.addAll(tiles);
    }

    if (_type == 'all' || _type == 'profiles') {
      section('PROFILS', r.users.map<Widget>((u) {
        final id = '${u['id']}'; final name = '${u['display_name'] ?? 'Utilisateur'}';
        final avatar = u['avatar_url'] as String?; final prof = '${u['profession'] ?? ''}';
        return ListTile(dense: true,
          leading: CircleAvatar(radius: 17, backgroundColor: Ent.greenPale,
            backgroundImage: (avatar != null && avatar.isNotEmpty) ? CachedNetworkImageProvider(avatar) : null,
            child: (avatar == null || avatar.isEmpty) ? const Icon(Icons.person_rounded, size: 17, color: Ent.greenDeep) : null),
          title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Ent.textMain(context))),
          subtitle: prof.isEmpty ? null : Text(prof, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, color: Ent.textSecondary(context))),
          onTap: () { final router = GoRouter.of(context); Navigator.pop(context); router.push('/network/profile/$id'); });
      }).toList());
    }
    if (_type == 'all' || _type == 'posts') {
      section('PUBLICATIONS', r.posts.map<Widget>((p) {
        final id = '${p['id']}'; final content = '${p['content'] ?? p['body'] ?? ''}';
        return ListTile(dense: true,
          leading: const Icon(Icons.article_outlined, size: 19, color: Ent.green),
          title: Text(content.isEmpty ? 'Publication' : content, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: Ent.textMain(context))),
          onTap: () { final router = GoRouter.of(context); Navigator.pop(context); router.push('/network/comments/$id'); });
      }).toList());
    }
    void itemSection(String title, List<HubMixItem> items) {
      section(title, items.map<Widget>((it) {
        final meta = mixKindMeta(it.kind);
        return ListTile(dense: true,
          leading: Container(width: 34, height: 34,
            decoration: BoxDecoration(color: meta.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(9)),
            child: Icon(meta.icon, size: 16, color: meta.color)),
          title: Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Ent.textMain(context))),
          subtitle: Text(meta.label, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: meta.color)),
          onTap: () => showMixQuickSheet(context, it));
      }).toList());
    }
    if (_type == 'all' || _type == 'market') itemSection('THIX MARKET', r.market);
    if (_type == 'all' || _type == 'info') itemSection('THIX INFO', r.info);
    if (_type == 'all' || _type == 'events') itemSection('ÉVÉNEMENTS', r.events);
    if (_type == 'all' || _type == 'videos') itemSection('VIDÉOS · THIX DIA', r.videos);
    return ListView(padding: const EdgeInsets.only(bottom: 12), children: children);
  }
}
