// lib/presentation/network/widgets/mix/mix_people_bands.dart
// Bandes "personnes" du fil : Talents à découvrir (capture 1) + Suggestions d'amis (capture 2).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:thix_id/models/network_connection.dart';
import '../../ent_kit.dart';
import 'mix_bands.dart'; // MixBandHeader

// Palette "forêt" des captures (Ent.green est devenu bleu saphir).
const Color _forest = Color(0xFF0E3B2E);
const Color _mint = Color(0xFFD1FAE5);
const Color _ring = Color(0xFFA7F3D0);
const Color _talent = Color(0xFF16A34A);

Widget _personAvatar(String? url, double size,
    {Color ring = _ring, double ringWidth = 2, Color bg = _mint, Color fg = _forest}) {
  Widget fb() => Container(color: bg, child: Icon(Icons.person_rounded, size: size * 0.45, color: fg));
  return Container(
    width: size, height: size, padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: ring, width: ringWidth)),
    child: ClipOval(
      child: (url != null && url.isNotEmpty)
          ? CachedNetworkImage(imageUrl: url, fit: BoxFit.cover, memCacheWidth: (size * 2.5).round(),
              errorWidget: (_, __, ___) => fb())
          : fb(),
    ),
  );
}

BoxDecoration _cardDeco(BuildContext c) => BoxDecoration(
  color: Ent.card(c), borderRadius: BorderRadius.circular(18),
  border: Border.all(color: Ent.hairline(c)),
  boxShadow: Ent.shadow(Ent.ink, a: 0.06, blur: 12, y: 4));

// ═══════════════ CAPTURE 1 : TALENTS À DÉCOUVRIR ═══════════════
class MixTalentsBand extends StatelessWidget {
  final List<NetworkConnection> users;
  final void Function(NetworkConnection) onConnect;
  final void Function(String id) onOpenProfile;
  final void Function(String id)? onDismiss;
  final VoidCallback? onSeeAll;
  const MixTalentsBand({super.key, required this.users, required this.onConnect,
    required this.onOpenProfile, this.onDismiss, this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    if (users.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        MixBandHeader(title: 'Talents à découvrir', icon: Icons.workspace_premium_rounded,
          color: _talent, onSeeAll: onSeeAll, seeAllLabel: 'Voir tout'),
        Padding(padding: const EdgeInsets.only(left: 16, bottom: 8),
          child: Text('Des compétences près de vous',
            style: TextStyle(fontSize: 11.5, color: Ent.textSecondary(context)))),
        SizedBox(height: 296, child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          itemCount: users.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (c, i) => _TalentCard(u: users[i],
            onConnect: onConnect, onOpenProfile: onOpenProfile, onDismiss: onDismiss),
        )),
      ]),
    );
  }
}

class _TalentCard extends StatelessWidget {
  final NetworkConnection u;
  final void Function(NetworkConnection) onConnect;
  final void Function(String id) onOpenProfile;
  final void Function(String id)? onDismiss;
  const _TalentCard({required this.u, required this.onConnect, required this.onOpenProfile, this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240, padding: const EdgeInsets.all(14), decoration: _cardDeco(context),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          _personAvatar(u.avatar, 64),
          const Spacer(),
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: _mint, borderRadius: BorderRadius.circular(Ent.rPill)),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.workspace_premium_rounded, size: 13, color: _talent),
              SizedBox(width: 4),
              Text('Talent', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _talent)),
            ])),
        ]),
        const SizedBox(height: 10),
        Text(u.name, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: Ent.textMain(context), letterSpacing: -0.2)),
        const SizedBox(height: 2),
        Text(u.title, maxLines: 2, overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, color: Ent.textSecondary(context), height: 1.25)),
        const SizedBox(height: 6),
        if (u.mutualConnections > 0)
          Row(children: [
            const Icon(Icons.people_outline_rounded, size: 12, color: _talent),
            const SizedBox(width: 4),
            Expanded(child: Text(u.formattedMutualConnections, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: _talent))),
          ]),
        const Spacer(),
        // Bouton principal (fidèle capture 1) → ouvre le profil.
        SizedBox(width: double.infinity, height: 42,
          child: ElevatedButton.icon(
            onPressed: () { HapticFeedback.selectionClick(); onOpenProfile(u.id); },
            style: ElevatedButton.styleFrom(backgroundColor: _forest, foregroundColor: Colors.white,
              elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
            label: const Text('Voir le profil', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
          )),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: SizedBox(height: 38,
            child: OutlinedButton.icon(
              onPressed: () => onOpenProfile(u.id),
              style: OutlinedButton.styleFrom(foregroundColor: Ent.textMain(context),
                side: BorderSide(color: Ent.hairline(context)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              icon: const Icon(Icons.arrow_forward_rounded, size: 15),
              label: const Text('Profil', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            ))),
          const SizedBox(width: 8),
          SizedBox(height: 38, width: 44,
            child: OutlinedButton(
              onPressed: () => _sheet(context),
              style: OutlinedButton.styleFrom(padding: EdgeInsets.zero,
                foregroundColor: Ent.textSecondary(context),
                side: BorderSide(color: Ent.hairline(context)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              child: const Icon(Icons.more_horiz_rounded, size: 18),
            )),
        ]),
      ]),
    );
  }

  void _sheet(BuildContext context) {
    showModalBottomSheet(context: context, backgroundColor: Ent.card(context),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: 10),
        ListTile(leading: const Icon(Icons.person_add_alt_1_rounded, color: _talent),
          title: const Text('Se connecter'),
          onTap: () { Navigator.pop(context); onConnect(u); onDismiss?.call(u.id); }),
        ListTile(leading: const Icon(Icons.chat_bubble_outline_rounded),
          title: const Text('Envoyer un message'),
          onTap: () { Navigator.pop(context); context.push('/network/chat/${u.id}', extra: u.name); }),
        if (onDismiss != null)
          ListTile(leading: const Icon(Icons.visibility_off_outlined),
            title: const Text('Masquer cette suggestion'),
            onTap: () { Navigator.pop(context); onDismiss!(u.id); }),
        const SizedBox(height: 8),
      ])));
  }
}

// ═══════════════ CAPTURE 2 : SUGGESTIONS D'AMIS ═══════════════
class MixFriendSuggestionsBand extends StatefulWidget {
  final List<NetworkConnection> users;
  final void Function(NetworkConnection) onConnect;
  final void Function(String id) onOpenProfile;
  final void Function(String id)? onDismiss;
  final VoidCallback? onSeeAll;
  final Map<String, String> followedBy; // id → "Suivi par X" (optionnel, cf. phase 2)
  const MixFriendSuggestionsBand({super.key, required this.users, required this.onConnect,
    required this.onOpenProfile, this.onDismiss, this.onSeeAll, this.followedBy = const {}});
  @override State<MixFriendSuggestionsBand> createState() => _MixFriendSuggestionsBandState();
}

class _MixFriendSuggestionsBandState extends State<MixFriendSuggestionsBand> {
  final Set<String> _busy = {};

  void _connect(NetworkConnection u) {
    if (_busy.contains(u.id)) return;
    setState(() => _busy.add(u.id));
    HapticFeedback.selectionClick();
    widget.onConnect(u); // _connect retire l'user du provider → la carte disparaît
    if (mounted) setState(() => _busy.remove(u.id));
  }

  @override
  Widget build(BuildContext context) {
    if (widget.users.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        MixBandHeader(title: "Suggestions d'amis", icon: Icons.group_add_rounded,
          color: Ent.green, onSeeAll: widget.onSeeAll, seeAllLabel: 'Voir tout'),
        SizedBox(height: 252, child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          itemCount: widget.users.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: _card,
        )),
      ]),
    );
  }

  Widget _card(BuildContext c, int i) {
    final u = widget.users[i];
    final busy = _busy.contains(u.id);
    final sub = widget.followedBy[u.id] ??
        (u.mutualConnections > 0 ? u.formattedMutualConnections : 'Suggestion pour vous');
    return Container(
      width: 188, padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: _cardDeco(c),
      child: Column(children: [
        Align(alignment: Alignment.centerRight,
          child: GestureDetector(
            onTap: widget.onDismiss == null ? null : () => widget.onDismiss!(u.id),
            child: Padding(padding: const EdgeInsets.all(4),
              child: Icon(Icons.close_rounded, size: 17, color: Ent.textSecondary(context))))),
        GestureDetector(onTap: () => widget.onOpenProfile(u.id),
          child: _personAvatar(u.avatar, 92, ring: Ent.hairline(context), ringWidth: 1.4,
            bg: Ent.greenPale, fg: Ent.greenDeep)),
        const SizedBox(height: 8),
        GestureDetector(onTap: () => widget.onOpenProfile(u.id),
          child: Text(u.name, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Ent.textMain(context)))),
        const SizedBox(height: 3),
        Text(sub, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 10.5, color: Ent.textSecondary(context), height: 1.25)),
        const Spacer(),
        SizedBox(width: double.infinity, height: 36,
          child: ElevatedButton(
            onPressed: busy ? null : () => _connect(u),
            style: ElevatedButton.styleFrom(backgroundColor: Ent.green, foregroundColor: Colors.white,
              elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: busy
                ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text("S'abonner", style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
          )),
      ]),
    );
  }
}
