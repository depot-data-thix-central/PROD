// lib/presentation/network/widgets/mix/mix_people_bands.dart
// ✅ v2 — charte NetworkProHome (encre/blanc, pills 28), cartes COMPACTES.
// Talents 196×248 (au lieu de 240×296) · Amis 172×232.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:thix_id/models/network_connection.dart';
import '../../ent_kit.dart';
import 'mix_bands.dart'; // MixBandHeader

class _N {
  static bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color bg(BuildContext c) => dark(c) ? const Color(0xFF000000) : Colors.white;
  static Color soft(BuildContext c) => dark(c) ? const Color(0xFF1C1C1E) : const Color(0xFFF4F4F5);
  static Color ink(BuildContext c) => dark(c) ? Colors.white : const Color(0xFF111111);
  static Color onInk(BuildContext c) => dark(c) ? Colors.black : Colors.white;
  static Color grey(BuildContext c) => dark(c) ? const Color(0xFFA1A1AA) : const Color(0xFF6B6B70);
  static Color line(BuildContext c) => dark(c) ? const Color(0xFF2C2C2E) : const Color(0xFFE8E8EA);
  static const Color ok = Color(0xFF16A34A);
}

Widget _avatar(String? url, double size, BuildContext c, {double ring = 1.4}) {
  Widget fb() => Container(
      color: _N.soft(c),
      child: Icon(Icons.person_rounded, size: size * 0.45, color: _N.grey(c)));
  return Container(
    width: size, height: size, padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
        shape: BoxShape.circle, border: Border.all(color: _N.line(c), width: ring)),
    child: ClipOval(
      child: (url != null && url.isNotEmpty)
          ? CachedNetworkImage(
              imageUrl: url, fit: BoxFit.cover,
              memCacheWidth: (size * 2.5).round(),
              errorWidget: (_, __, ___) => fb())
          : fb(),
    ),
  );
}

BoxDecoration _deco(BuildContext c) => BoxDecoration(
    color: _N.bg(c),
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: _N.line(c)),
    boxShadow: Ent.shadow(const Color(0xFF0A0A0B), a: 0.05, blur: 10, y: 3));

// ═══════════ TALENTS À DÉCOUVRIR (compact, neutre) ═══════════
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
        MixBandHeader(title: 'Talents à découvrir',
          icon: Icons.workspace_premium_rounded, color: _N.ink(context),
          onSeeAll: onSeeAll, seeAllLabel: 'Voir tout'),
        Padding(padding: const EdgeInsets.only(left: 16, bottom: 6),
          child: Text('Des compétences près de vous',
            style: TextStyle(fontSize: 11, color: _N.grey(context)))),
        SizedBox(height: 248, child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          itemCount: users.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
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
  const _TalentCard({required this.u, required this.onConnect,
    required this.onOpenProfile, this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 196, padding: const EdgeInsets.all(12), decoration: _deco(context),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          _avatar(u.avatar, 52, context),
          const Spacer(),
          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: _N.soft(context),
              borderRadius: BorderRadius.circular(Ent.rPill)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.workspace_premium_rounded, size: 11, color: _N.ink(context)),
              const SizedBox(width: 3),
              Text('Talent', style: TextStyle(fontSize: 10,
                fontWeight: FontWeight.w800, color: _N.ink(context))),
            ])),
        ]),
        const SizedBox(height: 8),
        Text(u.name, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800,
            color: _N.ink(context), letterSpacing: -0.2)),
        const SizedBox(height: 2),
        Text(u.title, maxLines: 2, overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11, color: _N.grey(context), height: 1.25)),
        const SizedBox(height: 4),
        if (u.mutualConnections > 0)
          Row(children: [
            Icon(Icons.people_outline_rounded, size: 11, color: _N.grey(context)),
            const SizedBox(width: 3),
            Expanded(child: Text(u.formattedMutualConnections, maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700,
                color: _N.grey(context)))),
          ]),
        const Spacer(),
        SizedBox(width: double.infinity, height: 36,
          child: ElevatedButton.icon(
            onPressed: () { HapticFeedback.selectionClick(); onOpenProfile(u.id); },
            style: ElevatedButton.styleFrom(
              backgroundColor: _N.ink(context), foregroundColor: _N.onInk(context),
              elevation: 0, padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            icon: const Icon(Icons.person_add_alt_1_rounded, size: 14),
            label: const Text('Voir le profil',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
          )),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(child: SizedBox(height: 32,
            child: OutlinedButton.icon(
              onPressed: () => onOpenProfile(u.id),
              style: OutlinedButton.styleFrom(
                foregroundColor: _N.ink(context), padding: EdgeInsets.zero,
                side: BorderSide(color: _N.line(context)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              icon: const Icon(Icons.arrow_forward_rounded, size: 13),
              label: const Text('Profil',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
            ))),
          const SizedBox(width: 6),
          SizedBox(height: 32, width: 38,
            child: OutlinedButton(
              onPressed: () => _sheet(context),
              style: OutlinedButton.styleFrom(padding: EdgeInsets.zero,
                foregroundColor: _N.grey(context),
                side: BorderSide(color: _N.line(context)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: const Icon(Icons.more_horiz_rounded, size: 16),
            )),
        ]),
      ]),
    );
  }

  void _sheet(BuildContext context) {
    showModalBottomSheet(context: context, backgroundColor: _N.bg(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: 10),
        ListTile(leading: Icon(Icons.person_add_alt_1_rounded, color: _N.ink(context)),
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

// ═══════════ SUGGESTIONS D'AMIS (compact, neutre) ═══════════
class MixFriendSuggestionsBand extends StatefulWidget {
  final List<NetworkConnection> users;
  final void Function(NetworkConnection) onConnect;
  final void Function(String id) onOpenProfile;
  final void Function(String id)? onDismiss;
  final VoidCallback? onSeeAll;
  final Map<String, String> followedBy;
  const MixFriendSuggestionsBand({super.key, required this.users,
    required this.onConnect, required this.onOpenProfile,
    this.onDismiss, this.onSeeAll, this.followedBy = const {}});
  @override State<MixFriendSuggestionsBand> createState() => _MixFriendSuggestionsBandState();
}

class _MixFriendSuggestionsBandState extends State<MixFriendSuggestionsBand> {
  final Set<String> _busy = {};

  void _connect(NetworkConnection u) {
    if (_busy.contains(u.id)) return;
    setState(() => _busy.add(u.id));
    HapticFeedback.selectionClick();
    widget.onConnect(u);
    widget.onDismiss?.call(u.id); // retire aussi du provider talents/Radar
    if (mounted) setState(() => _busy.remove(u.id));
  }

  @override
  Widget build(BuildContext context) {
    if (widget.users.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        MixBandHeader(title: "Suggestions d'amis", icon: Icons.group_add_rounded,
          color: _N.ink(context), onSeeAll: widget.onSeeAll, seeAllLabel: 'Voir tout'),
        SizedBox(height: 232, child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          itemCount: widget.users.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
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
      width: 172, padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
      decoration: _deco(c),
      child: Column(children: [
        Align(alignment: Alignment.centerRight,
          child: GestureDetector(
            onTap: widget.onDismiss == null ? null : () => widget.onDismiss!(u.id),
            child: Padding(padding: const EdgeInsets.all(4),
              child: Icon(Icons.close_rounded, size: 15, color: _N.grey(c))))),
        GestureDetector(onTap: () => widget.onOpenProfile(u.id),
          child: _avatar(u.avatar, 80, c)),
        const SizedBox(height: 6),
        GestureDetector(onTap: () => widget.onOpenProfile(u.id),
          child: Text(u.name, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: _N.ink(c)))),
        const SizedBox(height: 2),
        Text(sub, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 10, color: _N.grey(c), height: 1.25)),
        const Spacer(),
        SizedBox(width: double.infinity, height: 32,
          child: ElevatedButton(
            onPressed: busy ? null : () => _connect(u),
            style: ElevatedButton.styleFrom(
              backgroundColor: _N.ink(c), foregroundColor: _N.onInk(c), elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: busy
                ? SizedBox(width: 13, height: 13,
                    child: CircularProgressIndicator(strokeWidth: 2, color: _N.onInk(c)))
                : const Text("S'abonner",
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
          )),
      ]),
    );
  }
}
