// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/pages/teams/teams_list_page.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🌍 LISTE DES 24 ÉQUIPES QUALIFIÉES - CAN 2027
// ─ Vue Grille / Liste (toggle)
// ─ Recherche en temps réel (debounce 300ms)
// ─ Filtres : Groupe | Pays hôte | Qualifié
// ─ Optimisé : 24 équipes × images lazy loading
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/afcon_models.dart';
import '../../providers/afcon_match_provider.dart';
import 'team_detail_page.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🎨 CONSTANTES
// ═══════════════════════════════════════════════════════════════════════════

const Color _kGold = Color(0xFFFFB800);
const Color _kGreen = Color(0xFF006233);
const Color _kRed = Color(0xFFE30613);
const Color _kDark = Color(0xFF0A0E21);
const Color _kCardBg = Color(0xFF1A1F3A);
const Color _kSurface = Color(0xFF232A4D);

enum ViewMode { grid, list }
enum TeamFilter { all, hosts, qualified, eliminated }

// ═══════════════════════════════════════════════════════════════════════════
// 📄 PAGE PRINCIPALE
// ═══════════════════════════════════════════════════════════════════════════

class TeamsListPage extends ConsumerStatefulWidget {
  const TeamsListPage({super.key});

  @override
  ConsumerState<TeamsListPage> createState() => _TeamsListPageState();
}

class _TeamsListPageState extends ConsumerState<TeamsListPage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  ViewMode _viewMode = ViewMode.grid;
  TeamFilter _currentFilter = TeamFilter.all;
  GroupLetter? _selectedGroup;
  List<AfconTeam> _filteredTeams = [];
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
    _scrollController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _applyFilters();
    });
  }

  void _applyFilters() {
    final state = ref.read(afconNotifierProvider);
    var teams = state.teamsById.values.toList();

    // 1. Recherche textuelle
    final query = _searchController.text.toLowerCase().trim();
    if (query.isNotEmpty) {
      teams = teams.where((t) =>
        t.name.toLowerCase().contains(query) ||
        t.shortName.toLowerCase().contains(query) ||
        t.country.name.toLowerCase().contains(query)
      ).toList();
    }

    // 2. Filtre par groupe
    if (_selectedGroup != null) {
      final group = state.groupsByLetter[_selectedGroup!.name];
      if (group != null) {
        teams = teams.where((t) => group.teamIds.contains(t.id)).toList();
      }
    }

    // 3. Filtre par statut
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

    // 4. Tri alphabétique
    teams.sort((a, b) => a.name.compareTo(b.name));

    setState(() {
      _filteredTeams = teams;
      _isSearching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(afconNotifierProvider);

    // Initialiser si première fois
    if (_filteredTeams.isEmpty && state.teamsById.isNotEmpty && !_isSearching) {
      _filteredTeams = state.teamsById.values.toList()
        ..sort((a, b) => a.name.compareTo(b.name));
    }

    return Scaffold(
      backgroundColor: _kDark,
      appBar: AppBar(
        backgroundColor: _kDark,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Équipes qualifiées',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          // Toggle Grid/List
          IconButton(
            icon: Icon(
              _viewMode == ViewMode.grid
                  ? Icons.view_list
                  : Icons.grid_view,
              color: _kGold,
            ),
            onPressed: () {
              setState(() {
                _viewMode = _viewMode == ViewMode.grid ? ViewMode.list : ViewMode.grid;
              });
              HapticFeedback.selectionClick();
            },
            tooltip: _viewMode == ViewMode.grid ? 'Vue liste' : 'Vue grille',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // ═══ BARRE DE RECHERCHE ═══
          _SearchBar(
            controller: _searchController,
            isSearching: _isSearching,
            onClear: () {
              _searchController.clear();
              _applyFilters();
            },
          ),

          // ═══ FILTRES ═══
          _FilterSection(
            currentFilter: _currentFilter,
            selectedGroup: _selectedGroup,
            onFilterChanged: (filter) {
              setState(() => _currentFilter = filter);
              _applyFilters();
              HapticFeedback.selectionClick();
            },
            onGroupChanged: (group) {
              setState(() => _selectedGroup = group);
              _applyFilters();
              HapticFeedback.selectionClick();
            },
          ),

          // ═══ RÉSULTATS ═══
          Expanded(
            child: state.isLoading && state.teamsById.isEmpty
                ? const _TeamsLoadingSkeleton()
                : _filteredTeams.isEmpty
                    ? _NoResults(query: _searchController.text)
                    : _viewMode == ViewMode.grid
                        ? _TeamsGrid(
                            teams: _filteredTeams,
                            state: state,
                            onTeamTap: _navigateToTeam,
                          )
                        : _TeamsList(
                            teams: _filteredTeams,
                            state: state,
                            onTeamTap: _navigateToTeam,
                          ),
          ),

          // ═══ FOOTER COUNT ═══
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: _kSurface,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.groups, color: _kGold, size: 14),
                const SizedBox(width: 6),
                Text(
                  '${_filteredTeams.length} équipe${_filteredTeams.length > 1 ? 's' : ''} affichée${_filteredTeams.length > 1 ? 's' : ''}',
                  style: const TextStyle(color: Colors.white38, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToTeam(String teamId) {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TeamDetailPage(teamId: teamId)),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔍 BARRE DE RECHERCHE
// ═══════════════════════════════════════════════════════════════════════════

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final bool isSearching;
  final VoidCallback onClear;

  const _SearchBar({
    required this.controller,
    required this.isSearching,
    required this.onClear,
  });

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
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: _kGold,
                    ),
                  ),
                )
              : controller.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: Colors.white54, size: 20),
                      onPressed: onClear,
                    )
                  : null,
          filled: true,
          fillColor: Colors.white.withOpacity(0.08),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _kGold, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎛️ SECTION FILTRES (Statut + Groupe)
// ═══════════════════════════════════════════════════════════════════════════

class _FilterSection extends StatelessWidget {
  final TeamFilter currentFilter;
  final GroupLetter? selectedGroup;
  final ValueChanged<TeamFilter> onFilterChanged;
  final ValueChanged<GroupLetter?> onGroupChanged;

  const _FilterSection({
    required this.currentFilter,
    required this.selectedGroup,
    required this.onFilterChanged,
    required this.onGroupChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          // ═══ FILTRES STATUT ═══
          Row(
            children: [
              _StatusChip(
                label: 'Toutes',
                isSelected: currentFilter == TeamFilter.all,
                onTap: () => onFilterChanged(TeamFilter.all),
              ),
              const SizedBox(width: 8),
              _StatusChip(
                label: '🏟️ Hôtes',
                isSelected: currentFilter == TeamFilter.hosts,
                onTap: () => onFilterChanged(TeamFilter.hosts),
              ),
              const SizedBox(width: 8),
              _StatusChip(
                label: '✓ Qualifiées',
                isSelected: currentFilter == TeamFilter.qualified,
                onTap: () => onFilterChanged(TeamFilter.qualified),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ═══ FILTRE PAR GROUPE ═══
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _GroupChip(
                  label: 'Tous groupes',
                  isSelected: selectedGroup == null,
                  onTap: () => onGroupChanged(null),
                ),
                const SizedBox(width: 8),
                ...GroupLetter.values.map((letter) => _GroupChip(
                  label: letter.name,
                  isSelected: selectedGroup == letter,
                  color: AfconTheme.groupColors[GroupLetter.values.indexOf(letter)],
                  onTap: () => onGroupChanged(selectedGroup == letter ? null : letter),
                )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _StatusChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? _kGold : Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? _kGold : Colors.white24,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.black : Colors.white70,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _GroupChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color? color;
  final VoidCallback onTap;

  const _GroupChip({
    required this.label,
    required this.isSelected,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? (color ?? _kGold).withOpacity(0.3)
              : Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? (color ?? _kGold) : Colors.white24,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? (color ?? _kGold) : Colors.white54,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📱 VUE GRILLE (Cards compactes)
// ═══════════════════════════════════════════════════════════════════════════

class _TeamsGrid extends StatelessWidget {
  final List<AfconTeam> teams;
  final AfconState state;
  final ValueChanged<String> onTeamTap;

  const _TeamsGrid({
    required this.teams,
    required this.state,
    required this.onTeamTap,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.85,
      ),
      itemCount: teams.length,
      itemBuilder: (context, index) {
        final team = teams[index];
        return _TeamGridCard(
          team: team,
          onTap: () => onTeamTap(team.id),
        );
      },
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
    final isQualified = team.isQualified;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                if (isHost) _kGold.withOpacity(0.15) else Colors.white.withOpacity(0.08),
                _kCardBg,
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isHost
                  ? _kGold.withOpacity(0.5)
                  : isQualified
                      ? _kGreen.withOpacity(0.3)
                      : Colors.white12,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Drapeau
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isHost ? _kGold : Colors.white24,
                    width: isHost ? 3 : 1,
                  ),
                  boxShadow: isHost
                      ? [
                          BoxShadow(
                            color: _kGold.withOpacity(0.3),
                            blurRadius: 12,
                            spreadRadius: 2,
                          ),
                        ]
                      : null,
                ),
                child: ClipOval(
                  child: CachedNetworkImage(
                    imageUrl: team.flagUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      color: Colors.white12,
                      child: Center(
                        child: Text(
                          team.country.flagEmoji,
                          style: const TextStyle(fontSize: 32),
                        ),
                      ),
                    ),
                    errorWidget: (_, __, ___) => Center(
                      child: Text(team.country.flagEmoji, style: const TextStyle(fontSize: 32)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Nom
              Text(
                team.shortName,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),

              // Badges
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isHost)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: _kGold.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        '🏟️ HÔTE',
                        style: TextStyle(
                          color: _kGold,
                          fontSize: 8,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  if (isHost && isQualified) const SizedBox(width: 4),
                  if (isQualified)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: _kGreen.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        '✓ Q',
                        style: TextStyle(
                          color: _kGreen,
                          fontSize: 8,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 8),

              // Points & Position
              if (team.played > 0)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${team.points} pts',
                      style: const TextStyle(
                        color: _kGold,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '#${team.groupPosition}',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📋 VUE LISTE (Détails étendus)
// ═══════════════════════════════════════════════════════════════════════════

class _TeamsList extends StatelessWidget {
  final List<AfconTeam> teams;
  final AfconState state;
  final ValueChanged<String> onTeamTap;

  const _TeamsList({
    required this.teams,
    required this.state,
    required this.onTeamTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: teams.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final team = teams[index];
        final group = _getTeamGroup(state, team);
        return _TeamListTile(
          team: team,
          groupLetter: group?.letter,
          onTap: () => onTeamTap(team.id),
        );
      },
    );
  }

  AfconGroup? _getTeamGroup(AfconState state, AfconTeam team) {
    for (final group in state.groupsByLetter.values) {
      if (group.teamIds.contains(team.id)) return group;
    }
    return null;
  }
}

class _TeamListTile extends StatelessWidget {
  final AfconTeam team;
  final GroupLetter? groupLetter;
  final VoidCallback onTap;

  const _TeamListTile({
    required this.team,
    required this.groupLetter,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isHost = team.country.isHost;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _kCardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isHost ? _kGold.withOpacity(0.4) : Colors.white12,
            ),
          ),
          child: Row(
            children: [
              // Drapeau
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isHost ? _kGold : Colors.white24,
                    width: isHost ? 2 : 1,
                  ),
                ),
                child: ClipOval(
                  child: CachedNetworkImage(
                    imageUrl: team.flagUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      color: Colors.white12,
                      child: Center(
                        child: Text(team.country.flagEmoji, style: const TextStyle(fontSize: 20)),
                      ),
                    ),
                    errorWidget: (_, __, ___) => Center(
                      child: Text(team.country.flagEmoji, style: const TextStyle(fontSize: 20)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Infos principales
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            team.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isHost)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: _kGold.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'HÔTE',
                              style: TextStyle(
                                color: _kGold,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (groupLetter != null)
                          Text(
                            'Groupe ${groupLetter!.name}',
                            style: const TextStyle(color: Colors.white54, fontSize: 12),
                          ),
                        if (team.worldRanking != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            'FIFA #${team.worldRanking}',
                            style: const TextStyle(color: Colors.white38, fontSize: 11),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 12),

              // Stats rapides
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (team.played > 0) ...[
                    Text(
                      '${team.points} pts',
                      style: const TextStyle(
                        color: _kGold,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${team.won}V ${team.drawn}N ${team.lost}D',
                      style: const TextStyle(color: Colors.white38, fontSize: 10),
                    ),
                  ] else
                    const Text(
                      'À venir',
                      style: TextStyle(color: Colors.white38, fontSize: 11),
                    ),
                ],
              ),

              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, color: Colors.white24, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔧 ÉTATS (Loading / No Results)
// ═══════════════════════════════════════════════════════════════════════════

class _TeamsLoadingSkeleton extends StatelessWidget {
  const _TeamsLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.85,
      ),
      itemCount: 8,
      itemBuilder: (context, index) => Container(
        decoration: BoxDecoration(
          color: _kCardBg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(
          child: CircularProgressIndicator(color: _kGold, strokeWidth: 2),
        ),
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  final String query;
  const _NoResults({required this.query});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.search_off, size: 72, color: Colors.white24),
          const SizedBox(height: 16),
          Text(
            query.isNotEmpty
                ? 'Aucune équipe trouvée pour "$query"'
                : 'Aucune équipe ne correspond aux filtres',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'Essayez de modifier votre recherche ou vos filtres',
            style: TextStyle(color: Colors.white54, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
