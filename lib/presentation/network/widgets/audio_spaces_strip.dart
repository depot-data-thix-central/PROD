// lib/presentation/network/widgets/audio_spaces_strip.dart
// ============================================================================
// AUDIO SPACES STRIP — v2 « charte THIX HUB »
// • 🎨 Palette neutre _Ui, verre dépoli, pilules
// • 🔴 Point LIVE rouge fort pulsant sur CHAQUE carte (glow + halo)
// • 🟣 Accent violet conservé pour la thématique audio
// ============================================================================
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:thix_id/data/models/live/audio_space_model.dart';
import 'package:thix_id/l10n/app_localizations.dart';
import 'package:thix_id/presentation/network/live/audio_space_room_screen.dart';
import 'package:thix_id/presentation/network/live/create_audio_space_sheet.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🎨 PALETTE NEUTRE (identique au HUB)
// ═══════════════════════════════════════════════════════════════════════════
class _Ui {
  static const Color live = Color(0xFFE5484D);
  static bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color bg(BuildContext c) => dark(c) ? const Color(0xFF000000) : Colors.white;
  static Color soft(BuildContext c) => dark(c) ? const Color(0xFF1C1C1E) : const Color(0xFFF4F4F5);
  static Color text(BuildContext c) => dark(c) ? Colors.white : const Color(0xFF111111);
  static Color grey(BuildContext c) => dark(c) ? const Color(0xFFA1A1AA) : const Color(0xFF6B6B70);
  static Color line(BuildContext c) => dark(c) ? const Color(0xFF2C2C2E) : const Color(0xFFE8E8EA);
}

const Color _kAudioAccent = Color(0xFF7C4DFF);

// ═══════════════════════════════════════════════════════════════════════════
// PROVIDER
// ═══════════════════════════════════════════════════════════════════════════
final activeAudioSpacesProvider = StreamProvider.autoDispose<List<AudioSpace>>((ref) {
  try {
    return Supabase.instance.client
        .from('audio_spaces')
        .stream(primaryKey: ['id'])
        .eq('status', 'live')
        .limit(12)
        .map((rows) => rows
            .map(AudioSpace.fromMap)
            .where((s) => s.isLive && s.id.isNotEmpty)
            .toList());
  } catch (e) {
    debugPrint('[AudioSpaces] stream error: $e');
    return Stream.value(const <AudioSpace>[]);
  }
});

// ═══════════════════════════════════════════════════════════════════════════
// STRIP PRINCIPAL
// ═══════════════════════════════════════════════════════════════════════════
class AudioSpacesStrip extends ConsumerWidget {
  const AudioSpacesStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(activeAudioSpacesProvider);

    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (spaces) {
        if (spaces.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // ─── HEADER COMPACT ───
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _Ui.live.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: _Ui.live.withValues(alpha: 0.30)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const _LiveDot(),
                        const SizedBox(width: 5),
                        Text(
                          l10n.t('audio_space_live_title'),
                          style: TextStyle(
                            color: _Ui.live,
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => const CreateAudioSpaceSheet(),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _Ui.soft(context),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: _Ui.line(context)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add_rounded, size: 13, color: _Ui.text(context)),
                          const SizedBox(width: 3),
                          Text(
                            l10n.t('audio_space_create_short'),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: _Ui.text(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // ─── LISTE COMPACTE ───
              SizedBox(
                height: 86,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: spaces.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) => _CompactLiveSpaceCard(
                    space: spaces[i],
                    cta: l10n.t('audio_space_join'),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔴 CARTE COMPACTE — POINT LIVE ROUGE FORT EN HAUT À DROITE
// ═══════════════════════════════════════════════════════════════════════════
class _CompactLiveSpaceCard extends StatelessWidget {
  final AudioSpace space;
  final String cta;

  const _CompactLiveSpaceCard({required this.space, required this.cta});

  @override
  Widget build(BuildContext context) {
    final count = space.listenerCount + space.speakerCount;
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => AudioSpaceRoomScreen(space: space)),
      ),
      child: Container(
        width: 215,
        padding: const EdgeInsets.fromLTRB(12, 12, 10, 10),
        decoration: BoxDecoration(
          color: _Ui.bg(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _Ui.line(context)),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // ─── CONTENU ───
            Row(
              children: [
                // Icône audio (accent violet pour différencier)
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _kAudioAccent.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: _kAudioAccent.withValues(alpha: 0.25)),
                  ),
                  child: const Icon(Icons.graphic_eq_rounded, color: _kAudioAccent, size: 18),
                ),
                const SizedBox(width: 10),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        space.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                          color: _Ui.text(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(Icons.people_alt_rounded, size: 11, color: _Ui.grey(context)),
                          const SizedBox(width: 3),
                          Text(
                            '$count',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: _Ui.grey(context),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(Icons.mic_rounded, size: 10, color: _Ui.grey(context)),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              space.hostName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 10.5, color: _Ui.grey(context)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),

                // Bouton rejoindre — pilule neutre
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _Ui.text(context),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    cta,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: _Ui.bg(context),
                    ),
                  ),
                ),
              ],
            ),

            // ─── 🔴 POINT LIVE ROUGE FORT (glow + pulse + halo) ───
            Positioned(
              top: -4,
              right: -4,
              child: _LiveDotStrong(),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔴 POINT LIVE ROUGE FORT — pour chaque carte (glow + pulse + halo)
// ═══════════════════════════════════════════════════════════════════════════
class _LiveDotStrong extends StatefulWidget {
  const _LiveDotStrong();
  @override
  State<_LiveDotStrong> createState() => _LiveDotStrongState();
}

class _LiveDotStrongState extends State<_LiveDotStrong>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _halo;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
      ..repeat(reverse: true);
    _scale = Tween<double>(begin: 1.0, end: 1.18)
        .chain(CurveTween(curve: Curves.easeInOut))
        .animate(_ctrl);
    _halo = Tween<double>(begin: 0.25, end: 0.75).animate(_ctrl);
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
      builder: (_, __) {
        return Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: _Ui.bg(context),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, __) => Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: _Ui.live,
                  shape: BoxShape.circle,
                  boxShadow: [
                    // Halo rouge pulsant
                    BoxShadow(
                      color: _Ui.live.withValues(alpha: _halo.value),
                      blurRadius: 8,
                      spreadRadius: 2 * _halo.value,
                    ),
                    // Glow interne fort
                    BoxShadow(
                      color: _Ui.live.withValues(alpha: 0.9),
                      blurRadius: 3,
                      spreadRadius: 0,
                    ),
                  ],
                ),
                child: Transform.scale(
                  scale: _scale.value,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    margin: const EdgeInsets.all(3),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔴 POINT LIVE ROUGE FORT — dans le header (même style)
// ═══════════════════════════════════════════════════════════════════════════
class _LiveDot extends StatefulWidget {
  const _LiveDot();
  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
      ..repeat(reverse: true);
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
      builder: (_, __) => Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: _Ui.live,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: _Ui.live.withValues(alpha: 0.5 * _ctrl.value),
              blurRadius: 4,
              spreadRadius: 1.5 * _ctrl.value,
            ),
            BoxShadow(
              color: _Ui.live.withValues(alpha: 0.9),
              blurRadius: 2,
              spreadRadius: 0,
            ),
          ],
        ),
      ),
    );
  }
}
