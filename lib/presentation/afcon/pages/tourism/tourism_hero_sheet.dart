// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/tourism/tourism_hero_sheet.dart
// 🖼️ Admin : photos du hero banner Tourisme
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../hotels/hotel_ui.dart';
import 'tourism_repository.dart';
import 'tourism_ui.dart';

class TourismHeroSheet extends ConsumerStatefulWidget {
  const TourismHeroSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const TourismHeroSheet(),
      );

  @override
  ConsumerState<TourismHeroSheet> createState() => _TourismHeroSheetState();
}

class _TourismHeroSheetState extends ConsumerState<TourismHeroSheet> {
  bool _busy = false;

  Future<void> _add() async {
    setState(() => _busy = true);
    try {
      final url = await tourismPickUpload(folder: 'hero');
      if (url != null) {
        await tourismHeroAdd(url);
        ref.invalidate(tourismHeroProvider);
      }
    } catch (e) {
      if (mounted) hSnack(context, '$e');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _del(String id) async {
    try {
      await tourismHeroDelete(id);
      ref.invalidate(tourismHeroProvider);
    } catch (e) {
      if (mounted) hSnack(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = TL.of(context);
    final heroes = ref.watch(tourismHeroProvider).valueOrNull ?? [];
    return HSheet(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.t('h_title'), style: hT(16, w: FontWeight.w900)),
            const SizedBox(height: 12),
            if (heroes.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Center(child: Text(l.t('h_empty'), textAlign: TextAlign.center, style: hT(11.5, w: FontWeight.w500, c: HC.faint))),
              )
            else
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.6,
                children: [
                  for (final h in heroes)
                    Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(borderRadius: BorderRadius.circular(14), child: HImage(h.url)),
                        PositionedDirectional(
                          top: 6,
                          end: 6,
                          child: GestureDetector(
                            onTap: () => _del(h.id),
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: const BoxDecoration(color: HC.red, shape: BoxShape.circle),
                              child: const Icon(Icons.delete_rounded, color: Colors.white, size: 16),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _busy ? null : _add,
                style: FilledButton.styleFrom(
                  backgroundColor: HC.green,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: _busy
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.add_photo_alternate_rounded, size: 18),
                label: Text(l.t('h_add'), style: hT(12.5, c: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
