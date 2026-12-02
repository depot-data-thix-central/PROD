// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/hotels/hotel_hero_admin_sheet.dart
// 🖼️ Gestion des photos du hero banner (ADMIN uniquement — RLS + Storage)
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'hotel_repository.dart';
import 'hotel_ui.dart';

class HotelHeroAdminSheet extends ConsumerStatefulWidget {
  const HotelHeroAdminSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const HotelHeroAdminSheet(),
      );

  @override
  ConsumerState<HotelHeroAdminSheet> createState() => _HotelHeroAdminSheetState();
}

class _HotelHeroAdminSheetState extends ConsumerState<HotelHeroAdminSheet> {
  bool _busy = false;

  Future<void> _add() async {
    final imgs = await HotelRepo.pick(multiple: true);
    if (imgs.isEmpty) return;
    setState(() => _busy = true);
    try {
      await HotelRepo.addHero(imgs);
      ref.invalidate(hotelHeroProvider);
    } catch (e) {
      if (mounted) hSnack(context, HL.of(context).t('err_generic', a: {'e': '$e'}));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _delete(String id) async {
    setState(() => _busy = true);
    try {
      await HotelRepo.deleteHero(id);
      ref.invalidate(hotelHeroProvider);
    } catch (e) {
      if (mounted) hSnack(context, HL.of(context).t('err_generic', a: {'e': '$e'}));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = HL.of(context);
    final heroes = ref.watch(hotelHeroProvider);

    return HSheet(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.add_photo_alternate_rounded, color: HC.green),
                const SizedBox(width: 8),
                Expanded(child: Text(l.t('hero_admin'), style: hT(16, w: FontWeight.w900))),
              ],
            ),
            const SizedBox(height: 2),
            Text(l.t('hero_admin_sub'), style: hT(10.5, w: FontWeight.w500, c: HC.faint)),
            const SizedBox(height: 14),
            heroes.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator(color: HC.green)),
              ),
              error: (e, _) => Text(l.t('err_generic', a: {'e': '$e'}), style: hT(11, c: HC.red)),
              data: (list) => list.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      child: Center(child: Text(l.t('hero_empty'), style: hT(12, w: FontWeight.w600, c: HC.faint))),
                    )
                  : GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 16 / 9,
                      children: [
                        for (final h in list)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                HImage(h.url),
                                PositionedDirectional(
                                  top: 6,
                                  end: 6,
                                  child: GestureDetector(
                                    onTap: _busy ? null : () => _delete(h.id),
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
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _busy ? null : _add,
                style: FilledButton.styleFrom(
                  backgroundColor: HC.green,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: _busy
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.upload_rounded, size: 18),
                label: Text(l.t('hero_add'), style: hT(12.5, c: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
