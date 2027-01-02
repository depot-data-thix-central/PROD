//lib/features/network/presentation/providers/mix_engine.dart
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum MixSize { compact, normal, large }

class MixSpec {
  final String id;
  final int weight;        // poids relatif (probabilité)
  final int max;           // occurrences max par session (3 par défaut)
  final int gap;           // nb mini de posts entre 2 occurrences
  final List<MixSize> sizes; // répète une taille pour la pondérer
  const MixSpec(this.id,
      {this.weight = 10, this.max = 3, this.gap = 8,
       this.sizes = const [MixSize.normal, MixSize.normal, MixSize.compact, MixSize.large]});
}

class MixSlot {
  final String id; final MixSize size; final int nth; // nth = 0,1,2 (variété du contenu)
  const MixSlot(this.id, this.size, this.nth);
}

/// Seed stable pendant le scroll ; renouvelé au pull-to-refresh / changement d'onglet.
final mixSeedProvider = StateProvider<int>(
    (ref) => DateTime.now().millisecondsSinceEpoch & 0x7fffffff);

class MixEngine {
  MixEngine({required this.specs, required this.seed,
      this.density = 0.6, this.muted = const {}});
  final List<MixSpec> specs;
  final int seed;
  final double density;      // proba d'insérer une carte à un emplacement
  final Set<String> muted;

  /// plan[i] = carte à insérer APRÈS le post i (null = rien).
  /// Déterministe : même seed => même préfixe, même après loadMore.
  List<MixSlot?> plan(int posts) {
    final rng = Random(seed);
    final counts = <String, int>{};
    final last = <String, int>{};
    final out = List<MixSlot?>.filled(posts + 40, null);
    for (var i = 0; i < out.length; i++) {
      final place = i == 1 || rng.nextDouble() < density; // 1ère carte garantie tôt
      if (!place) continue;
      final ok = specs.where((s) =>
          !muted.contains(s.id) &&
          (counts[s.id] ?? 0) < s.max &&
          i - (last[s.id] ?? -100) >= s.gap).toList();
      if (ok.isEmpty) continue;
      final total = ok.fold<int>(0, (a, s) => a + s.weight);
      var r = rng.nextInt(total);
      var pick = ok.last;
      for (final s in ok) { r -= s.weight; if (r < 0) { pick = s; break; } }
      final size = pick.sizes[rng.nextInt(pick.sizes.length)];
      final nth = counts[pick.id] ?? 0;
      counts[pick.id] = nth + 1;
      last[pick.id] = i;
      out[i] = MixSlot(pick.id, size, nth);
    }
    return out;
  }
}
