// lib/presentation/network/widgets/mix/weather_location_sheet.dart
// Sélecteur de ville météo : villes rapides RDC + recherche mondiale (Open-Meteo).
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:thix_id/features/network/presentation/providers/hub_mix_providers.dart';
import '../../ent_kit.dart';
import 'mix_cards.dart';

const _kQuickSpots = <WeatherSpot>[
  WeatherSpot(-4.325, 15.322, 'Kinshasa', subtitle: 'RD Congo'),
  WeatherSpot(-11.664, 27.479, 'Lubumbashi', subtitle: 'RD Congo'),
  WeatherSpot(-1.679, 29.222, 'Goma', subtitle: 'RD Congo'),
  WeatherSpot(-2.508, 28.860, 'Bukavu', subtitle: 'RD Congo'),
  WeatherSpot(0.516, 25.190, 'Kisangani', subtitle: 'RD Congo'),
  WeatherSpot(-5.947, 13.411, 'Matadi', subtitle: 'RD Congo'),
  WeatherSpot(-6.136, 23.597, 'Mbuji-Mayi', subtitle: 'RD Congo'),
  WeatherSpot(1.562, 30.248, 'Bunia', subtitle: 'RD Congo'),
];

void showWeatherLocationSheet(BuildContext context) {
  showModalBottomSheet(
    context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(ctx).height * 0.7,
        child: const MixSheetShell(child: _WeatherLocBody()),
      ),
    ),
  );
}

class _WeatherLocBody extends ConsumerStatefulWidget {
  const _WeatherLocBody();
  @override
  ConsumerState<_WeatherLocBody> createState() => _WeatherLocBodyState();
}

class _WeatherLocBodyState extends ConsumerState<_WeatherLocBody> {
  final _ctrl = TextEditingController();
  Timer? _debounce;
  List<WeatherSpot> _results = const [];
  bool _loading = false;

  @override
  void dispose() { _debounce?.cancel(); _ctrl.dispose(); super.dispose(); }

  void _onChanged(String q) {
    setState(() {});
    _debounce?.cancel();
    if (q.trim().length < 2) { setState(() { _results = const []; _loading = false; }); return; }
    setState(() => _loading = true);
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      final r = await searchWeatherCities(q);
      if (mounted) setState(() { _results = r; _loading = false; });
    });
  }

  Future<void> _pick(WeatherSpot s) async {
    HapticFeedback.selectionClick();
    await ref.read(weatherLocationProvider.notifier).setManual(s);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(weatherLocationProvider).valueOrNull;
    final showQuick = _ctrl.text.trim().length < 2;
    final items = showQuick ? _kQuickSpots : _results;
    return Column(children: [
      const MixSheetHandle(),
      Padding(padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
        child: Row(children: [
          const Icon(Icons.location_city_rounded, size: 18, color: Ent.green),
          const SizedBox(width: 8),
          Text('Ma ville · Météo', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: Ent.textMain(context))),
        ])),
      Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
        child: TextField(
          controller: _ctrl, autofocus: true, onChanged: _onChanged,
          style: TextStyle(fontSize: 13.5, color: Ent.textMain(context)),
          decoration: InputDecoration(
            hintText: 'Rechercher une ville (monde entier)…',
            hintStyle: TextStyle(fontSize: 12.5, color: Ent.textSecondary(context)),
            prefixIcon: const Icon(Icons.search_rounded, size: 19, color: Ent.green),
            filled: true, fillColor: Ent.surface(context),
            contentPadding: const EdgeInsets.symmetric(vertical: 10),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(Ent.rPill), borderSide: BorderSide.none),
          ),
        )),
      if (showQuick)
        Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          child: Align(alignment: Alignment.centerLeft,
            child: Text('VILLES RAPIDES · RD CONGO', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Ent.textSecondary(context), letterSpacing: 0.6)))),
      Expanded(child: _loading
        ? const Center(child: CircularProgressIndicator(color: Ent.green, strokeWidth: 2.5))
        : (!showQuick && items.isEmpty)
          ? Center(child: Text('Aucune ville trouvée', style: TextStyle(fontSize: 12.5, color: Ent.textSecondary(context))))
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 16),
              itemCount: items.length,
              itemBuilder: (c, i) {
                final s = items[i];
                final isCurrent = current != null && current.city == s.city;
                return ListTile(dense: true,
                  leading: Icon(isCurrent ? Icons.check_circle_rounded : Icons.place_outlined, size: 19, color: isCurrent ? Ent.green : Ent.zincLight),
                  title: Text(s.city, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Ent.textMain(context))),
                  subtitle: s.subtitle.isEmpty ? null : Text(s.subtitle, style: TextStyle(fontSize: 10.5, color: Ent.textSecondary(context))),
                  onTap: () => _pick(s));
              },
            )),
    ]);
  }
}
