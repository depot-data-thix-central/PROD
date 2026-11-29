// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/widgets/top_scorers_widget.dart
// ═══════════════════════════════════════════════════════════════════════════
// ⚽ CLASSEMENT DES BUTEURS — CAN 2027 (Kenya 🇰🇪 · Ouganda 🇺🇬 · Tanzanie 🇹🇿)
// ─ 100 % branché sur afconNotifierProvider : aucune donnée simulée
// ─ Podium or / argent / bronze pour le top 3
// ─ 3 modes : Buts · Passes décisives · Score Fantasy
// ─ Filtre par poste + recherche debounce 250 ms (nom / club / sélection)
// ─ États réels : chargement, erreur + retry, vide + rafraîchir, périmé
// ─ Pull-to-refresh, partage du top 10, fiche joueur en bottom sheet
// ─ Perf : select() ciblés, RepaintBoundary, memCacheWidth borné, Semantics
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/afcon_models.dart';
import '../pages/teams/team_detail_page.dart';
import '../providers/afcon_match_provider.dart';
import 'team_flag_chip.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🎨 PALETTE
// ═══════════════════════════════════════════════════════════════════════════

const Color _kGold = Color(0xFFFFB800);
const Color _kSilver = Color(0xFFC9D4E4);
const Color _kBronze = Color(0xFFCD7F32);
const Color _kGreen = Color(0xFF006233);
const Color _kRed = Color(0xFFE30613);
const Color _kBlue = Color(0xFF2E9BFF);
const Color _kDark = Color(0xFF0A0E21);
const Color _kCardBg = Color(0xFF1A1F3A);
const Color _kSurface = Color(0xFF232A4D);

// ═══════════════════════════════════════════════════════════════════════════
// 🧮 MODES DE CLASSEMENT & FILTRES
// ═══════════════════════════════════════════════════════════════════════════

enum ScorerRanking {
  goals('Buts', Icons.sports_soccer, _kGold),
  assists('Passes D.', Icons.handshake, _kBlue),
  fantasy('Fantasy', Icons.auto_graph, _kGreen);

  const ScorerRanking(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;

  int valueOf(AfconPlayer p) {
    switch (this) {
      case ScorerRanking.goals:
        return p.goals;
      case ScorerRanking.assists:
        return p.assists;
      case ScorerRanking.fantasy:
        return p.performanceScore;
    }
  }

  String get unit {
    switch (this) {
      case ScorerRanking.goals:
        return 'buts';
      case ScorerRanking.assists:
        return 'passes';
      case ScorerRanking.fantasy:
        return 'pts';
    }
  }
}

enum ScorerPositionFilter {
  all('Tous', null),
  forward('ATT', PlayerPosition.forward),
  midfielder('MIL', PlayerPosition.midfielder),
  defender('DEF', PlayerPosition.defender),
  keeper('GAR', PlayerPosition.goalkeeper);

  const ScorerPositionFilter(this.label, this.position);
  final String label;
  final PlayerPosition? position;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔌 SOURCES — DÉRIÉES UNIQUEMENT DU STATE RÉEL
// ═══════════════════════════════════════════════════════════════════════════

/// Joueurs réellement chargés par le provider (API / cache Hive).
final afconScorersProvider = Provider<List<AfconPlayer>>((ref) {
  final players = ref.watch(afconNotifierProvider.select((s) => s.playersById));
  return players.values.toList(growable: false);
});

final afconScorerTeamProvider = Provider.family<AfconTeam?, String>((ref, teamId) {
  return ref.watch(afconNotifierProvider.select((s) => s.teamsById))[teamId];
});

final afconScorerTeamLabelProvider = Provider.family<String, String>((ref, teamId) {
  final team = ref.watch(afconScorerTeamProvider(teamId));
  return team?.shortName ?? 'Sélection non chargée';
});

// ═══════════════════════════════════════════════════════════════════════════
// 🏅 WIDGET PRINCIPAL
// ═══════════════════════════════════════════════════════════════════════════

class TopScorersWidget extends ConsumerStatefulWidget {
  /// Nombre maximum de lignes affichées après le podium.
  final int maxRows;

  /// Afficher le podium top 3.
  final bool showPodium;

  /// Afficher la barre de recherche.
  final bool showSearch;

  const TopScorersWidget({
    super.key,
    this.maxRows = 25,
    this.showPodium = true,
    this.showSearch = true,
  });

  @override
  ConsumerState<TopScorersWidget> createState() => _TopScorersWidgetState();
}

class _TopScorersWidgetState extends ConsumerState<TopScorersWidget> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  ScorerRanking _ranking = ScorerRanking.goals;
  ScorerPositionFilter _position = ScorerPositionFilter.all;
  String _query = '';
  bool _isRetrying = false;

  @override
  void initState() {
    super.initState();
    // Amorçage unique : si l'écran est ouvert directement sans bootstrap.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final s = ref.read(afconNotifierProvider);
      if (s.playersById.isEmpty && !s.isLoading) {
        ref.read(afconNotifierProvider.notifier).initialize();
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────────────
  // 🔎 RECHERCHE
  // ─────────────────────────────────────────────────────────────────────

  void _onSearchChanged(String raw) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      setState(() {
        _query = AfconSanitizer.sanitizeText(raw).trim().toLowerCase();
      });
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() => _query = '');
  }

  void _resetFilters() {
    _clearSearch();
    setState(() => _position = ScorerPositionFilter.all);
    HapticFeedback.selectionClick();
  }

  // ─────────────────────────────────────────────────────────────────────
  // 🧮 TRI
  // ─────────────────────────────────────────────────────────────────────

  List<AfconPlayer> _ranked(
    List<AfconPlayer> source,
    Map<String, AfconTeam> teams,
  ) {
    var list = source.toList();

    if (_position.position != null) {
      list = list.where((p) => p.position == _position.position).toList();
    }

    if (_query.length >= 2) {
      list = list.where((p) {
        final full = '${p.firstName} ${p.lastName}'.toLowerCase();
        final club = (p.club ?? '').toLowerCase();
        final team = teams[p.teamId];
        final teamName = (team?.name ?? '').toLowerCase();
        final teamShort = (team?.shortName ?? '').toLowerCase();
        return full.contains(_query) ||
            club.contains(_query) ||
            teamName.contains(_query) ||
            teamShort.contains(_query);
      }).toList();
    }

    list.sort((a, b) {
      final primary = _ranking.valueOf(b).compareTo(_ranking.valueOf(a));
      if (primary != 0) return primary;
      final tieGoals = b.goals.compareTo(a.goals);
      if (tieGoals != 0) return tieGoals;
      final tieAssists = b.assists.compareTo(a.assists);
      if (tieAssists != 0) return tieAssists;
      final fewerCards = (a.yellowCards + a.redCards * 3)
          .compareTo(b.yellowCards + b.redCards * 3);
      if (fewerCards != 0) return fewerCards;
      return a.lastName.compareTo(b.lastName);
    });

    return list;
  }

  // ─────────────────────────────────────────────────────────────────────
  // 🔄 ACTIONS RÉELLES
  // ─────────────────────────────────────────────────────────────────────

  Future<void> _reload() async {
    if (_isRetrying) return;
    setState(() => _isRetrying = true);
    try {
      await ref.read(afconNotifierProvider.notifier).initialize();
    } finally {
      if (mounted) setState(() => _isRetrying = false);
    }
  }

  void _openPlayer(AfconPlayer player) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _PlayerSheet(player: player, ranking: _ranking),
    );
  }

  Future<void> _shareRanking(List<AfconPlayer> ranked) async {
    HapticFeedback.mediumImpact();
    final teams = ref.read(afconNotifierProvider).teamsById;
    final buffer = StringBuffer()
      ..writeln('🏆 CAN 2027 — Classement ${_ranking.label}')
      ..writeln('');
    for (var i = 0; i < ranked.length && i < 10; i++) {
      final p = ranked[i];
      final medal = i == 0
          ? '🥇'
          : i == 1
              ? '🥈'
              : i == 2
                  ? '🥉'
                  : '${i + 1}.';
      final team = teams[p.teamId]?.shortName ?? '';
      buffer.writeln(
        '$medal ${_safeName(p)}${team.isEmpty ? '' : ' ($team)'}'
        ' — ${_ranking.valueOf(p)} ${_ranking.unit}',
      );
    }
    await Clipboard.setData(ClipboardData(text: buffer.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Classement copié dans le presse-papiers'),
        backgroundColor: _kGreen,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────
  // 🖼️ BUILD
  // ─────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final players = ref.watch(afconScorersProvider);
    final teams = ref.watch(afconNotifierProvider.select((s) => s.teamsById));
    final isLoading = ref.watch(afconNotifierProvider.select((s) => s.isLoading));
    final error = ref.watch(afconNotifierProvider.select((s) => s.errorMessage));
    final lastUpdated = ref.watch(afconNotifierProvider.select((s) => s.lastUpdated));

    // ─── Aucun joueur : chargement / erreur / vide ───
    if (players.isEmpty) {
      if (isLoading) return const _ScorersSkeleton();

      if (error != null && error.isNotEmpty) {
        return _RefreshableState(
          onRefresh: _reload,
          child: _ScorersError(message: error, onRetry: _reload),
        );
      }

      return _RefreshableState(
        onRefresh: _reload,
        child: _ScorersEmpty(
          message: 'Aucune statistique de joueur disponible pour le moment.\n'
              'Les classements se remplissent dès les premiers matchs.',
          actionLabel: 'Rafraîchir',
          onAction: _reload,
        ),
      );
    }

    final ranked = _ranked(players, teams);
    final hasFilters = _query.isNotEmpty || _position != ScorerPositionFilter.all;

    final controls = _Controls(
      ranking: _ranking,
      position: _position,
      searchController: _searchController,
      showSearch: widget.showSearch,
      lastUpdated: lastUpdated,
      onRanking: (r) => setState(() => _ranking = r),
      onPosition: (p) => setState(() => _position = p),
      onSearchChanged: _onSearchChanged,
      onSearchClear: _clearSearch,
      onShare: ranked.isEmpty ? null : () => _shareRanking(ranked),
    );

    if (ranked.isEmpty) {
      return RefreshIndicator(
        onRefresh: _reload,
        color: _kGold,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            controls,
            const SizedBox(height: 24),
            _ScorersEmpty(
              message: hasFilters
                  ? 'Aucun joueur ne correspond à votre recherche.'
                  : 'Aucun joueur enregistré à ce poste.',
              actionLabel: hasFilters ? 'Réinitialiser les filtres' : null,
              onAction: hasFilters ? _resetFilters : null,
            ),
          ],
        ),
      );
    }

    final showPodium = widget.showPodium && ranked.length >= 3 && !hasFilters;
    final podium = showPodium ? ranked.take(3).toList() : const <AfconPlayer>[];
    final rest = showPodium
        ? ranked.skip(3).take(widget.maxRows).toList()
        : ranked.take(widget.maxRows).toList();
    final rankOffset = showPodium ? 4 : 1;
    final maxValue = math.max(1, _ranking.valueOf(ranked.first));
    final hidden = ranked.length - rest.length - podium.length;

    return RefreshIndicator(
      onRefresh: _reload,
      color: _kGold,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          controls,

          // ─── Bandeau d'erreur non bloquant (données périmées) ───
          if (error != null && error.isNotEmpty) ...[
            const SizedBox(height: 12),
            _StaleBanner(message: error, onRetry: _reload, busy: _isRetrying),
          ],

          const SizedBox(height: 18),

          if (showPodium) ...[
            _Podium(players: podium, ranking: _ranking, onTap: _openPlayer),
            const SizedBox(height: 22),
          ],

          _ListHeader(
            ranking: _ranking,
            count: ranked.length,
            shown: rest.length + podium.length,
          ),
          const SizedBox(height: 8),

          ...List.generate(rest.length, (i) {
            final player = rest[i];
            return Padding(
              key: ValueKey('scorer_${player.id}'),
              padding: const EdgeInsets.only(bottom: 8),
              child: _ScorerRow(
                player: player,
                rank: i + rankOffset,
                ranking: _ranking,
                maxValue: maxValue,
                onTap: () => _openPlayer(player),
              ),
            );
          }),

          if (hidden > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(
                child: Text(
                  '+ $hidden autre${hidden > 1 ? 's' : ''} joueur${hidden > 1 ? 's' : ''}',
                  style: const TextStyle(color: Colors.white24, fontSize: 11),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎛️ CONTRÔLES
// ═══════════════════════════════════════════════════════════════════════════

class _Controls extends StatelessWidget {
  final ScorerRanking ranking;
  final ScorerPositionFilter position;
  final TextEditingController searchController;
  final bool showSearch;
  final DateTime? lastUpdated;
  final ValueChanged<ScorerRanking> onRanking;
  final ValueChanged<ScorerPositionFilter> onPosition;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onSearchClear;
  final VoidCallback? onShare;

  const _Controls({
    required this.ranking,
    required this.position,
    required this.searchController,
    required this.showSearch,
    required this.lastUpdated,
    required this.onRanking,
    required this.onPosition,
    required this.onSearchChanged,
    required this.onSearchClear,
    required this.onShare,
  });

  String get _updatedLabel {
    final d = lastUpdated;
    if (d == null) return 'Synchronisation…';
    final local = d.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return 'Mis à jour à $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ─── Mode de classement ───
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: ScorerRanking.values.map((r) {
              final active = r == ranking;
              return Expanded(
                child: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onRanking(r);
                  },
                  borderRadius: BorderRadius.circular(9),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: active ? r.color : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(r.icon,
                            size: 15,
                            color: active ? Colors.black : Colors.white54),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            r.label,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: active ? Colors.black : Colors.white54,
                              fontSize: 12,
                              fontWeight:
                                  active ? FontWeight.bold : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 10),

        // ─── Filtres par poste ───
        SizedBox(
          height: 30,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: ScorerPositionFilter.values.map((p) {
              final active = p == position;
              return Padding(
                padding: const EdgeInsets.only(right: 7),
                child: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onPosition(p);
                  },
                  borderRadius: BorderRadius.circular(15),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: active ? _kGold.withOpacity(0.18) : Colors.transparent,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: active ? _kGold : Colors.white.withOpacity(0.14),
                      ),
                    ),
                    child: Text(
                      p.label,
                      style: TextStyle(
                        color: active ? _kGold : Colors.white54,
                        fontSize: 11,
                        fontWeight: active ? FontWeight.bold : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        // ─── Recherche ───
        if (showSearch) ...[
          const SizedBox(height: 12),
          TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            style: const TextStyle(color: Colors.white, fontSize: 13),
            maxLength: 40,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              counterText: '',
              hintText: 'Rechercher un joueur, un club, une sélection…',
              hintStyle: const TextStyle(color: Colors.white38, fontSize: 12.5),
              prefixIcon: const Icon(Icons.search, color: _kGold, size: 18),
              suffixIcon: searchController.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, color: Colors.white54, size: 16),
                      onPressed: onSearchClear,
                    ),
              filled: true,
              fillColor: Colors.white.withOpacity(0.06),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: _kGold, width: 1.3),
              ),
            ),
          ),
        ],

        // ─── Horodatage réel + partage ───
        const SizedBox(height: 10),
        Row(
          children: [
            const Icon(Icons.sync, size: 12, color: Colors.white38),
            const SizedBox(width: 5),
            Text(
              _updatedLabel,
              style: const TextStyle(color: Colors.white38, fontSize: 10),
            ),
            const Spacer(),
            if (onShare != null)
              InkWell(
                onTap: onShare,
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.ios_share, size: 14, color: _kGold),
                      SizedBox(width: 5),
                      Text(
                        'Partager le top 10',
                        style: TextStyle(
                          color: _kGold,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏆 PODIUM
// ═══════════════════════════════════════════════════════════════════════════

class _Podium extends StatelessWidget {
  final List<AfconPlayer> players;
  final ScorerRanking ranking;
  final ValueChanged<AfconPlayer> onTap;

  const _Podium({
    required this.players,
    required this.ranking,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        height: 214,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: _PodiumStep(
                player: players[1],
                place: 2,
                color: _kSilver,
                height: 132,
                ranking: ranking,
                onTap: () => onTap(players[1]),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: _PodiumStep(
                player: players[0],
                place: 1,
                color: _kGold,
                height: 180,
                ranking: ranking,
                crowned: true,
                onTap: () => onTap(players[0]),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _PodiumStep(
                player: players[2],
                place: 3,
                color: _kBronze,
                height: 112,
                ranking: ranking,
                onTap: () => onTap(players[2]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PodiumStep extends StatelessWidget {
  final AfconPlayer player;
  final int place;
  final Color color;
  final double height;
  final ScorerRanking ranking;
  final bool crowned;
  final VoidCallback onTap;

  const _PodiumStep({
    required this.player,
    required this.place,
    required this.color,
    required this.height,
    required this.ranking,
    required this.onTap,
    this.crowned = false,
  });

  @override
  Widget build(BuildContext context) {
    final avatarSize = crowned ? 56.0 : 42.0;

    return Semantics(
      button: true,
      label: 'Rang $place, ${_safeName(player)}, '
          '${ranking.valueOf(player)} ${ranking.unit}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (crowned)
              const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Icon(Icons.emoji_events, color: _kGold, size: 22),
              ),
            _PlayerAvatar(player: player, size: avatarSize, accent: color, glow: true),
            const SizedBox(height: 8),
            Container(
              height: height,
              padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [color.withOpacity(0.28), _kCardBg],
                ),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                border: Border.all(color: color.withOpacity(0.4)),
              ),
              child: Column(
                children: [
                  Text(
                    '$place',
                    style: TextStyle(
                      color: color,
                      fontSize: crowned ? 22 : 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _shortLabel(player),
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: crowned ? 12.5 : 11,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${ranking.valueOf(player)}',
                    style: TextStyle(
                      color: color,
                      fontSize: crowned ? 26 : 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    ranking.unit,
                    style: const TextStyle(color: Colors.white38, fontSize: 9),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🖼️ AVATAR JOUEUR (aucun appel réseau si pas de photo)
// ═══════════════════════════════════════════════════════════════════════════

class _PlayerAvatar extends StatelessWidget {
  final AfconPlayer player;
  final double size;
  final Color accent;
  final bool glow;

  const _PlayerAvatar({
    required this.player,
    required this.size,
    required this.accent,
    this.glow = false,
  });

  @override
  Widget build(BuildContext context) {
    final url = player.photoUrl?.trim() ?? '';
    final hasPhoto = url.isNotEmpty && Uri.tryParse(url)?.hasScheme == true;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: accent, width: glow ? 2.5 : 1.4),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: accent.withOpacity(0.35),
                  blurRadius: 14,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: ClipOval(
        child: hasPhoto
            ? CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                memCacheWidth: (size * 3).round(),
                fadeInDuration: const Duration(milliseconds: 150),
                placeholder: (_, __) => _AvatarFallback(color: accent, size: size),
                errorWidget: (_, __, ___) =>
                    _AvatarFallback(color: accent, size: size),
              )
            : _AvatarFallback(color: accent, size: size),
      ),
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  final Color color;
  final double size;

  const _AvatarFallback({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: color.withOpacity(0.18),
      child: Icon(Icons.person, color: color, size: size * 0.5),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📋 EN-TÊTE + LIGNES
// ═══════════════════════════════════════════════════════════════════════════

class _ListHeader extends StatelessWidget {
  final ScorerRanking ranking;
  final int count;
  final int shown;

  const _ListHeader({
    required this.ranking,
    required this.count,
    required this.shown,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 4, height: 18, color: ranking.color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Classement — ${ranking.label}',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Text(
          '$shown / $count',
          style: const TextStyle(color: Colors.white38, fontSize: 11),
        ),
      ],
    );
  }
}

class _ScorerRow extends ConsumerWidget {
  final AfconPlayer player;
  final int rank;
  final ScorerRanking ranking;
  final int maxValue;
  final VoidCallback onTap;

  const _ScorerRow({
    required this.player,
    required this.rank,
    required this.ranking,
    required this.maxValue,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(afconScorerTeamProvider(player.teamId));
    final teamLabel = ref.watch(afconScorerTeamLabelProvider(player.teamId));
    final value = ranking.valueOf(player);
    final ratio = maxValue <= 0 ? 0.0 : (value / maxValue).clamp(0.0, 1.0);

    return RepaintBoundary(
      child: Semantics(
        button: true,
        label: 'Rang $rank, ${_safeName(player)}, $teamLabel, '
            '$value ${ranking.unit}',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _kCardBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: player.isStarPlayer
                      ? _kGold.withOpacity(0.22)
                      : Colors.white.withOpacity(0.07),
                ),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 24,
                    child: Text(
                      '$rank',
                      style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  _PlayerAvatar(player: player, size: 36, accent: _kBlue),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                _safeName(player),
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (player.isCaptain) ...[
                              const SizedBox(width: 5),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 1),
                                decoration: BoxDecoration(
                                  color: _kGold,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: const Text(
                                  'C',
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                            if (player.isStarPlayer) ...[
                              const SizedBox(width: 4),
                              const Icon(Icons.star, color: _kGold, size: 11),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            if (team != null)
                              Text(
                                team.country.flagEmoji,
                                style: const TextStyle(fontSize: 11),
                              )
                            else
                              const Icon(Icons.flag, size: 10, color: Colors.white24),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                teamLabel,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white38, fontSize: 10.5),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _positionShort(player.position),
                              style: const TextStyle(
                                  color: Colors.white24, fontSize: 10),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 3,
                            backgroundColor: Colors.white.withOpacity(0.07),
                            valueColor:
                                AlwaysStoppedAnimation<Color>(ranking.color),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$value',
                        style: TextStyle(
                          color: ranking.color,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        ranking.unit,
                        style: const TextStyle(color: Colors.white24, fontSize: 9),
                      ),
                    ],
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right, size: 18, color: Colors.white24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 👤 FICHE JOUEUR
// ═══════════════════════════════════════════════════════════════════════════

class _PlayerSheet extends ConsumerWidget {
  final AfconPlayer player;
  final ScorerRanking ranking;

  const _PlayerSheet({required this.player, required this.ranking});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(afconScorerTeamProvider(player.teamId));
    final teamLabel = ref.watch(afconScorerTeamLabelProvider(player.teamId));

    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: _kDark,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),

              // ─── Identité ───
              Row(
                children: [
                  _PlayerAvatar(player: player, size: 68, accent: ranking.color),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _safeName(player),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '#${player.jerseyNumber} · ${_positionShort(player.position)}'
                          '${player.age != null ? " · ${player.age} ans" : ""}',
                          style: const TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            if (team != null)
                              TeamFlagChip.small(team: team)
                            else
                              const Icon(Icons.flag, size: 14, color: Colors.white24),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                teamLabel,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // ─── Statistiques ───
              Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: _kCardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _SheetStat(label: 'Buts', value: player.goals, color: _kGold),
                    _sheetDivider(),
                    _SheetStat(
                        label: 'Passes D.', value: player.assists, color: _kBlue),
                    _sheetDivider(),
                    _SheetStat(
                      label: 'Fantasy',
                      value: player.performanceScore,
                      color: _kGreen,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // ─── Détails ───
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _kSurface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    _SheetLine(
                      icon: Icons.business,
                      label: 'Club',
                      value: (player.club ?? '').trim().isEmpty
                          ? 'Non communiqué'
                          : player.club!.trim(),
                    ),
                    const SizedBox(height: 8),
                    _SheetLine(
                      icon: Icons.style,
                      label: 'Cartons',
                      value:
                          '${player.yellowCards} jaune(s) · ${player.redCards} rouge(s)',
                    ),
                    if (player.isCaptain) ...[
                      const SizedBox(height: 8),
                      const _SheetLine(
                        icon: Icons.military_tech,
                        label: 'Rôle',
                        value: 'Capitaine de la sélection',
                      ),
                    ],
                    if (player.isStarPlayer) ...[
                      const SizedBox(height: 8),
                      const _SheetLine(
                        icon: Icons.star,
                        label: 'Statut',
                        value: 'Joueur à suivre',
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // ─── Navigation sélection ───
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: team == null
                      ? null
                      : () {
                          Navigator.pop(context);
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => TeamDetailPage(teamId: team.id),
                            ),
                          );
                        },
                  icon: const Icon(Icons.shield, size: 18),
                  label: Text(
                    team == null
                        ? 'Sélection non chargée'
                        : 'Voir la sélection — ${team.shortName}',
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kGold,
                    foregroundColor: Colors.black,
                    disabledBackgroundColor: Colors.white12,
                    disabledForegroundColor: Colors.white38,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sheetDivider() => Container(width: 1, height: 34, color: Colors.white12);
}

class _SheetStat extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _SheetStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$value',
          style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
      ],
    );
  }
}

class _SheetLine extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SheetLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: Colors.white38),
        const SizedBox(width: 8),
        Text('$label : ',
            style: const TextStyle(color: Colors.white38, fontSize: 12)),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔧 ÉTATS RÉELS
// ═══════════════════════════════════════════════════════════════════════════

class _RefreshableState extends StatelessWidget {
  final Future<void> Function() onRefresh;
  final Widget child;

  const _RefreshableState({required this.onRefresh, required this.child});

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: _kGold,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 16),
        children: [child],
      ),
    );
  }
}

class _StaleBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final bool busy;

  const _StaleBanner({
    required this.message,
    required this.onRetry,
    required this.busy,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _kRed.withOpacity(0.10),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: _kRed.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_tethering_error, size: 16, color: _kRed),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 11.5),
            ),
          ),
          const SizedBox(width: 8),
          busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: _kRed),
                )
              : TextButton(
                  onPressed: onRetry,
                  style: TextButton.styleFrom(
                    foregroundColor: _kRed,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 32),
                  ),
                  child: const Text('Réessayer',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                ),
        ],
      ),
    );
  }
}

class _ScorersSkeleton extends StatefulWidget {
  const _ScorersSkeleton();

  @override
  State<_ScorersSkeleton> createState() => _ScorersSkeletonState();
}

class _ScorersSkeletonState extends State<_ScorersSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: 8,
          itemBuilder: (_, __) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            height: 62,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                begin: Alignment(-1 + t * 2, -0.3),
                end: Alignment(1 + t * 2, 0.3),
                colors: const [_kCardBg, _kSurface, _kCardBg],
                stops: const [0.1, 0.5, 0.9],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ScorersEmpty extends StatelessWidget {
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _ScorersEmpty({
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.sports_soccer, size: 56, color: Colors.white24),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54, fontSize: 13, height: 1.5),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.refresh, size: 16),
                label: Text(actionLabel!),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _kGold,
                  side: const BorderSide(color: _kGold),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ScorersError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ScorersError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 56, color: _kRed),
            const SizedBox(height: 14),
            const Text(
              'Impossible de charger les statistiques',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54, fontSize: 12.5, height: 1.5),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Réessayer'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kGold,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🛠️ HELPERS
// ═══════════════════════════════════════════════════════════════════════════

String _safeName(AfconPlayer p) {
  final first = p.firstName.trim();
  final last = p.lastName.trim();
  if (first.isEmpty && last.isEmpty) return 'Joueur';
  if (first.isEmpty) return last;
  if (last.isEmpty) return first;
  return '$first $last';
}

String _shortLabel(AfconPlayer p) {
  final first = p.firstName.trim();
  final last = p.lastName.trim();
  if (last.isEmpty) return first.isEmpty ? 'Joueur' : first;
  if (first.isEmpty) return last;
  return '${first.substring(0, 1)}. $last';
}

String _positionShort(PlayerPosition p) {
  switch (p) {
    case PlayerPosition.goalkeeper:
      return 'GAR';
    case PlayerPosition.defender:
      return 'DEF';
    case PlayerPosition.midfielder:
      return 'MIL';
    case PlayerPosition.forward:
      return 'ATT';
  }
}
