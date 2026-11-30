// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/pages/teams/teams_list_page.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🌍 LISTE DES 24 SÉLECTIONS CAN 2027 — grille/liste toggle + filtres
import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/afcon_models.dart';
import '../../providers/afcon_match_provider.dart';
import '../../widgets/team_flag_chip.dart';
import 'team_detail_page.dart';

const Color _kDark = Color(0xFF0A0E21);
const Color _kCardBg = Color(0xFF1A1F3A);
const Color _kGold = Color(0xFFFFB800);
const Color _kGreen = Color(0xFF006233);

enum ViewMode { grid, list }
enum TeamFilter { all, hosts, qualified, eliminated }

class TeamsListPage extends ConsumerStatefulWidget {
  const TeamsListPage({super.key});
  @override
  ConsumerState<TeamsListPage> createState() => _TeamsListPageState();
}

class _TeamsListPageState extends ConsumerState<TeamsListPage> {
  final TextEditingController _searchController = TextEditingController();
  ViewMode _viewMode = ViewMode.grid;
  TeamFilter _currentFilter = TeamFilter.all;
  GroupLetter? _selectedGroup;
  List<AfconTeam> _filtered = const [];
  bool _isSearching = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _applyFilters);
  }

  void _applyFilters() {
    final state = ref.read(afconNotifierProvider);
    var teams = state.teamsById.values.toList();

    final q = _searchController.text.toLowerCase().trim();
    if (q.isNotEmpty) {
      teams = teams.where((t) =>
          t.name.toLowerCase().contains(q) ||
          t.shortName.toLowerCase().contains(q) ||
          t.country.name.toLowerCase().contains(q)).toList();
    }

    if (_selectedGroup != null) {
      final group = state.groupsByLetter[_selectedGroup!.name];
      if (group != null) {
        teams = teams.where((t) => group.teamIds.contains(t.id)).toList();
      }
    }

    switch (_currentFilter) {
      case TeamFilter.hosts:
        teams = teams.where((t) => t.country.isHost).toList();
        break;
      case TeamFilter.qualified:
        teams = teams.where((t) => t.isQualified).toList();
        break;
      case TeamFilter.eliminated:
        teams = teams.where((t) => !t.isQualified && t.played > 0).toList();
        break;
      case TeamFilter.all:
        break;
    }

    teams.sort((a, b) => a.name.compareTo(b.name));
    if (mounted) {
      setState(() {
        _filtered = teams;
        _isSearching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(afconNotifierProvider);

    if (_filtered.isEmpty && state.teamsById.isNotEmpty && !_isSearching) {
      _filtered = state.teamsById.values.toList()..sort((a, b) => a.name.compareTo(b.name));
    }

    return Scaffold(
      backgroundColor: _kDark,
      appBar: AppBar(
        backgroundColor: _kDark,
        elevation: 0,
        centerTitle: true,
        title: const Text('Équipes qualifiées',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        actions: [
          IconButton(
            icon: Icon(_viewMode == ViewMode.grid ? Icons.view_list : Icons.grid_view, color: _kGold),
            onPressed: () {
              setState(() => _viewMode = _viewMode == ViewMode.grid ? ViewMode.list : ViewMode.grid);
              HapticFeedback.selectionClick();
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          _SearchBar(
            controller: _searchController,
            isSearching: _isSearching,
            onClear: () {
              _searchController.clear();
              _applyFilters();
            },
          ),
          _FilterSection(
            currentFilter: _currentFilter,
            selectedGroup: _selectedGroup,
            onFilterChanged: (f) { setState(() => _currentFilter = f); _applyFilters(); },
            onGroupChanged: (g) { setState(() => _selectedGroup = g); _applyFilters(); },
          ),
          Expanded(
            child: state.isLoading && state.teamsById.isEmpty
                ? const _LoadingSkeleton()
                : _filtered.isEmpty
                    ? const _NoResults()
                    : _viewMode == ViewMode.grid
                        ? _TeamsGrid(teams: _filtered, onTap: _openTeam)
                        : _TeamsList(teams: _filtered, state: state, onTap: _openTeam),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: const Color(0xFF232A4D),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.groups, color: _kGold, size: 14),
                const SizedBox(width: 6),
                Text('${_filtered.length} équipe${_filtered.length > 1 ? 's' : ''}',
                    style: const TextStyle(color: Colors.white38, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openTeam(String id) {
    HapticFeedback.lightImpact();
    Navigator.push(context, MaterialPageRoute(builder: (_) => TeamDetailPage(teamId: id)));
  }
}

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final bool isSearching;
  final VoidCallback onClear;
  const _SearchBar({required this.controller, required this.isSearching, required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      child: TextField(
        controller: controller,
        style: const TextStyle(color: Colors.white, fontSize: 15),
        decoration: InputDecoration(
          hintText: 'Rechercher une équipe...',
          hintStyle: const TextStyle(color: Colors.white38, fontSize: 14),
          prefixIcon: const Icon(Icons.search, color: _kGold),
          suffixIcon: isSearching
              ? const Padding(padding: EdgeInsets.all(12),
                  child: SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: _kGold)))
              : controller.text.isNotEmpty
                  ? IconButton(icon: const Icon(Icons.clear, color: Colors.white54), onPressed: onClear)
                  : null,
          filled: true,
          fillColor: Colors.white.withOpacity(0.08),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _kGold, width: 1.5)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }
}

class _FilterSection extends StatelessWidget {
  final TeamFilter currentFilter;
  final GroupLetter? selectedGroup;
  final ValueChanged<TeamFilter> onFilterChanged;
  final ValueChanged<GroupLetter?> onGroupChanged;

  const _FilterSection({
    required this.currentFilter, required this.selectedGroup,
    required this.onFilterChanged, required this.onGroupChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(children: [
        Row(children: [
          _StatusChip(label: 'Toutes', selected: currentFilter == TeamFilter.all,
              onTap: () => onFilterChanged(TeamFilter.all)),
          const SizedBox(width: 8),
          _StatusChip(label: '🏟️ Hôtes', selected: currentFilter == TeamFilter.hosts,
              onTap: () => onFilterChanged(TeamFilter.hosts)),
          const SizedBox(width: 8),
          _StatusChip(label: '✓ Qualifiées', selected: currentFilter == TeamFilter.qualified,
              onTap: () => onFilterChanged(TeamFilter.qualified)),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          height: 36,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            _GroupChip(label: 'Tous groupes', selected: selectedGroup == null,
                onTap: () => onGroupChanged(null)),
            const SizedBox(width: 8),
            ...GroupLetter.values.map((l) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _GroupChip(label: l.name, selected: selectedGroup == l,
                  onTap: () => onGroupChanged(selectedGroup == l ? null : l)),
            )),
          ]),
        ),
      ]),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _StatusChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? _kGold : Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? _kGold : Colors.white24),
        ),
        child: Text(label,
            style: TextStyle(
                color: selected ? Colors.black : Colors.white70,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                fontSize: 12)),
      ),
    );
  }
}

class _GroupChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _GroupChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? _kGold.withOpacity(0.3) : Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? _kGold : Colors.white24),
        ),
        child: Text(label,
            style: TextStyle(
                color: selected ? _kGold : Colors.white54,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                fontSize: 12)),
      ),
    );
  }
}

class _TeamsGrid extends StatelessWidget {
  final List<AfconTeam> teams;
  final ValueChanged<String> onTap;
  const _TeamsGrid({required this.teams, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.85),
      itemCount: teams.length,
      itemBuilder: (c, i) => _TeamGridCard(team: teams[i], onTap: () => onTap(teams[i].id)),
    );
  }
}

class _TeamGridCard extends StatelessWidget {
  final AfconTeam team;
  final VoidCallback onTap;
  const _TeamGridCard({required this.team, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isHost = team.country.isHost;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [isHost ? _kGold.withOpacity(0.15) : Colors.white.withOpacity(0.08), _kCardBg],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isHost ? _kGold.withOpacity(0.5) : Colors.white12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 64, height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: isHost ? _kGold : Colors.white24, width: isHost ? 3 : 1),
                ),
                child: ClipOval(
                  child: CachedNetworkImage(
                    imageUrl: team.flagUrl, fit: BoxFit.cover,
                    placeholder: (_, __) => Container(color: Colors.white12,
                        child: Center(child: Text(team.country.flagEmoji, style: const TextStyle(fontSize: 32)))),
                    errorWidget: (_, __, ___) => Center(child: Text(team.country.flagEmoji, style: const TextStyle(fontSize: 32))),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(team.shortName,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                  textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
              if (team.played > 0) ...[
                const SizedBox(height: 8),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('${team.points} pts',
                      style: const TextStyle(color: _kGold, fontWeight: FontWeight.bold, fontSize: 12)),
                  const SizedBox(width: 8),
                  Text('#${team.groupPosition}',
                      style: const TextStyle(color: Colors.white54, fontSize: 11)),
                ]),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TeamsList extends StatelessWidget {
  final List<AfconTeam> teams;
  final AfconState state;
  final ValueChanged<String> onTap;
  const _TeamsList({required this.teams, required this.state, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: teams.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (c, i) {
        final team = teams[i];
        return TeamChipWithName(
          team: team,
          showPoints: team.played > 0,
          showRanking: team.worldRanking != null,
          onTap: () => onTap(team.id),
          trailingChevron: true,
        );
      },
    );
  }
}

class _LoadingSkeleton extends StatelessWidget {
  const _LoadingSkeleton();
  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.85),
      itemCount: 8,
      itemBuilder: (_, __) => Container(
        decoration: BoxDecoration(color: _kCardBg, borderRadius: BorderRadius.circular(16)),
        child: const Center(child: CircularProgressIndicator(color: _kGold, strokeWidth: 2)),
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults();
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 72, color: Colors.white24),
          SizedBox(height: 16),
          Text('Aucune équipe trouvée',
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
