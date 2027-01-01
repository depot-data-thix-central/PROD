// lib/presentation/network/widgets/mix/language_sheet.dart
// Sélecteur multilingue — réutilise le LocaleController EXISTANT (7 langues, RTL, persistance).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:thix_id/l10n/locale_controller.dart';
import '../../ent_kit.dart';
import 'mix_cards.dart';

void showLanguageSheet(BuildContext context) {
  showModalBottomSheet(
    context: context, backgroundColor: Colors.transparent,
    builder: (_) => MixSheetShell(child: SafeArea(child: Consumer(builder: (ctx, ref, __) {
      final controller = ref.watch(localeControllerProvider);
      final current = controller.locale.languageCode;
      final useSystem = controller.useSystem;
      return Column(mainAxisSize: MainAxisSize.min, children: [
        const MixSheetHandle(),
        Padding(padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: Row(children: [
            const Icon(Icons.translate_rounded, size: 18, color: Ent.green),
            const SizedBox(width: 8),
            Text('Langue de l\'application', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: Ent.textMain(ctx))),
          ])),
        Flexible(child: ListView(shrinkWrap: true, children: [
          ListTile(dense: true,
            leading: const Icon(Icons.phone_android_rounded, size: 19, color: Ent.zinc),
            title: Text('Système', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Ent.textMain(ctx))),
            trailing: useSystem ? const Icon(Icons.check_circle_rounded, size: 18, color: Ent.green) : null,
            onTap: () async {
              HapticFeedback.selectionClick();
              await ref.read(localeControllerProvider.notifier).setSystem();
              if (ctx.mounted) Navigator.pop(ctx);
            }),
          ...kSupportedLanguages.values.map((lang) => ListTile(dense: true,
            leading: Text(lang.flag ?? '🌐', style: const TextStyle(fontSize: 19)),
            title: Text(lang.nativeName, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Ent.textMain(ctx))),
            subtitle: Text(lang.englishName, style: TextStyle(fontSize: 10, color: Ent.textSecondary(ctx))),
            trailing: (!useSystem && current == lang.code) ? const Icon(Icons.check_circle_rounded, size: 18, color: Ent.green) : null,
            onTap: () async {
              HapticFeedback.selectionClick();
              await ref.read(localeControllerProvider.notifier).setLocale(Locale(lang.code));
              if (ctx.mounted) Navigator.pop(ctx);
            })),
        ])),
        const SizedBox(height: 8),
      ]);
    }))),
  );
}
