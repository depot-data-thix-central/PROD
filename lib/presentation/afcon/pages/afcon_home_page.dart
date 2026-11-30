// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/pages/afcon_home_page.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🏠 PAGE D'ACCUEIL CAN 2027 - HUB CENTRAL
// Architecture : Feature-First | State : Riverpod | UI : Material 3
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../models/afcon_models.dart';
import '../providers/afcon_match_provider.dart';
import 'matches/match_detail_page.dart';
import 'teams/team_detail_page.dart';
import 'groups/group_standings_page.dart';
import 'news/afcon_news_detail_page.dart';
import '../widgets/live_match_card.dart' hide UpcomingMatchCard;
import '../widgets/upcoming_match_card.dart';
import '../widgets/top_scorers_widget.dart';
import '../widgets/news_carousel_widget.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🎨 CHARTE GRAPHIQUE CAN 2027 (Inspiration CAF)
// ═══════════════════════════════════════════════════════════════════════════

class AfconTheme {
  AfconTheme._();

  // Couleurs officielles (or, vert africain, rouge passion)
  static const Color primaryGold = Color(0xFFFFB800);
  static const Color deepGreen = Color(0xFF006233);
  static const Color passionateRed = Color(0xFFE30613);
  static const Color midnightBlack = Color(0xFF0A0E21);
  static const Color softGray = Color(0xFFF5F7FA);
  static const Color liveRed = Color(0xFFFF3B30);

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0A0E21), Color(0xFF006233), Color(0xFF0A0E21)],
    stops: [0.0, 0.6, 1.0],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1A1F3A), Color(0xFF2D3561)],
  );

  static const List<Color> groupColors = [
    Color(0xFFFFB800), // Groupe A - Or
    Color(0xFF006233), // Groupe B - Vert
    Color(0xFFE30613), // Groupe C - Rouge
    Color(0xFF1E90FF), // Groupe D - Bleu
    Color(0xFF9333EA), // Groupe E - Violet
    Color(0xFFEF4444), // Groupe F - Corail
    Color(0xFF10B981), // Groupe G - Émeraude
    Color(0xFFF59E0B), // Groupe H - Ambre
  ];
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏠 PAGE PRINCIPALE
// ═══════════════════════════════════════════════════════════════════════════

class AfconHomePage extends ConsumerStatefulWidget {
  const AfconHomePage({super.key});

  @override
  ConsumerState<AfconHomePage> createState() => _AfconHomePageState();
}

class _AfconHomePageState extends ConsumerState<AfconHomePage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final ScrollController _scrollController;
  late final TabController _tabController;
  late AnimationController _livePulseController;
  late Animation<double> _livePulseAnimation;

  final ValueNotifier<double> _scrollOffset = ValueNotifier(0);
  Timer? _autoRefreshTimer;

  // Onglets : Live | Calendrier | Groupes | Buteurs | News
  final List<String> _tabs = ['En Direct', 'Calendrier', 'Groupes', 'Buteurs', 'News'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scrollController = ScrollController()
      ..addListener(_onScroll);
    _tabController = TabController(length: _tabs.length, vsync: this);

    _livePulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    _livePulseAnimation = CurvedAnimation(
      parent: _livePulseController,
      curve: Curves.easeInOut,
    );

    // Bootstrap initial
    Future.microtask(() {
      ref.read(afconNotifierProvider.notifier).initialize();
    });

    // Auto-refresh toutes les 30s pour les lives
    _startAutoRefresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _tabController.dispose();
    _livePulseController.dispose();
    _autoRefreshTimer?.cancel();
    _scrollOffset.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Pause refresh en background pour économiser batterie/data
    if (state == AppLifecycleState.paused) {
      _autoRefreshTimer?.cancel();
    } else if (state == AppLifecycleState.resumed) {
      _startAutoRefresh();
      ref.read(afconNotifierProvider.notifier).refreshMatches();
    }
  }

  void _startAutoRefresh() {
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) {
        ref.read(afconNotifierProvider.notifier).refreshMatches();
      }
    });
  }

  void _onScroll() {
    _scrollOffset.value = _scrollController.offset;
  }

  Future<void> _onRefresh() async {
    await ref.read(afconNotifierProvider.notifier).refreshMatches();
  }

  void _showSearchSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _AfconSearchSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(afconNotifierProvider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AfconTheme.midnightBlack,
      body: NestedScrollView(
        controller: _scrollController,
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          _buildSliverAppBar(innerBoxIsScrolled),
          _buildSliverTabBar(),
        ],
        body: RefreshIndicator(
          onRefresh: _onRefresh,
          color: AfconTheme.primaryGold,
          child: TabBarView(
            controller: _tabController,
            children: [
              _LiveMatchesTab(state: state),
              _ScheduleTab(state: state),
              _GroupsTab(state: state),
              const _TopScorersTab(),
              const _NewsTab(),
            ],
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🎨 SLIVER APP BAR (Header premium)
  // ═════════════════════════════════════════════════════════════════════

  Widget _buildSliverAppBar(bool innerBoxIsScrolled) {
    return SliverAppBar(
      expandedHeight: 180,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: AfconTheme.midnightBlack,
      flexibleSpace: ValueListenableBuilder<double>(
        valueListenable: _scrollOffset,
        builder: (context, offset, child) {
          final opacity = (offset / 180).clamp(0.0, 1.0);
          return FlexibleSpaceBar(
            title: AnimatedOpacity(
              opacity: opacity,
              duration: const Duration(milliseconds: 200),
              child: const Text(
                'CAN 2027',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
            background: Container(
              decoration: const BoxDecoration(
                gradient: AfconTheme.heroGradient,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Logo CAN en filigrane
                  Positioned(
                    right: -30,
                    bottom: -20,
                    child: Opacity(
                      opacity: 0.15,
                      child: Icon(
                        Icons.sports_soccer,
                        size: 200,
                        color: AfconTheme.primaryGold,
                      ),
                    ),
                  ),
                  // Contenu principal du header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 70, 20, 20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _CountdownWidget(),
                        const SizedBox(height: 8),
                        const Text(
                          'Coupe d\'Afrique des Nations',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const Text(
                          'Kenya 🇰🇪 • Ouganda 🇺🇬 • Tanzanie 🇹🇿',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      actions: [
        _AnimatedSearchButton(onTap: _showSearchSheet),
        const SizedBox(width: 8),
        IconButton(
          icon: const Icon(Icons.notifications_outlined, color: Colors.white),
          onPressed: () {
            // Navigation vers centre de notifications
          },
          tooltip: 'Notifications',
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildSliverTabBar() {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _SliverTabBarDelegate(
        TabBar(
          controller: _tabController,
          isScrollable: false,
          labelColor: AfconTheme.primaryGold,
          unselectedLabelColor: Colors.white54,
          indicatorColor: AfconTheme.primaryGold,
          indicatorWeight: 3,
          indicatorSize: TabBarIndicatorSize.label,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
          tabs: _tabs.map((tab) {
            if (tab == 'En Direct') {
              return Tab(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _livePulseAnimation,
                      builder: (context, child) {
                        return Container(
                          margin: const EdgeInsets.only(right: 6),
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: AfconTheme.liveRed.withOpacity(
                              0.5 + _livePulseAnimation.value * 0.5,
                            ),
                            shape: BoxShape.circle,
                          ),
                        );
                      },
                    ),
                    Text(tab),
                  ],
                ),
              );
            }
            return Tab(text: tab);
          }).toList(),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔴 TAB 1 : MATCHES EN DIRECT
// ═══════════════════════════════════════════════════════════════════════════

class _LiveMatchesTab extends StatelessWidget {
  final AfconState state;
  const _LiveMatchesTab({required this.state});

  @override
  Widget build(BuildContext context) {
    final liveMatches = state.liveMatches;

    if (state.isLoading && state.matches.isEmpty) {
      return const _LoadingState();
    }

    if (liveMatches.isEmpty) {
      return _EmptyState(
        icon: Icons.sports_soccer_outlined,
        title: 'Aucun match en direct',
        subtitle: 'Les prochains matchs commenceront bientôt',
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Bandeau LIVE
        _LiveBanner(count: liveMatches.length),
        const SizedBox(height: 16),

        // Matches en direct (ListView pour performance)
        ...liveMatches.map((match) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: LiveMatchCard(
              match: match,
              homeTeam: state.teamById(match.homeTeamId),
              awayTeam: state.teamById(match.awayTeamId),
              events: state.eventsByMatchId[match.id] ?? [],
              onTap: () => _navigateToMatchDetail(context, match.id),
            ),
          );
        }).toList(),

        // Section "À venir bientôt"
        if (state.upcomingMatches.isNotEmpty) ...[
          const SizedBox(height: 24),
          _SectionHeader(
            title: 'Prochains matchs',
            actionText: 'Tout voir',
            onTap: () {
              // Scroll vers l'onglet calendrier
            },
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 160,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: state.upcomingMatches.take(5).length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final match = state.upcomingMatches[index];
                return SizedBox(
                  width: 280,
                  child: UpcomingMatchCard(
                    match: match,
                    homeTeam: state.teamById(match.homeTeamId),
                    awayTeam: state.teamById(match.awayTeamId),
                    onTap: () => _navigateToMatchDetail(context, match.id),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📅 TAB 2 : CALENDRIER (Avec filtres par date)
// ═══════════════════════════════════════════════════════════════════════════

class _ScheduleTab extends StatefulWidget {
  final AfconState state;
  const _ScheduleTab({required this.state});

  @override
  State<_ScheduleTab> createState() => _ScheduleTabState();
}

class _ScheduleTabState extends State<_ScheduleTab> {
  DateTime _selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Sélecteur de date horizontal
        _DatePickerStrip(
          selectedDate: _selectedDate,
          onDateSelected: (date) => setState(() => _selectedDate = date),
        ),
        Expanded(
          child: Builder(builder: (context) {
            final matches = widget.state.matches.where((m) {
              return m.scheduledAt.year == _selectedDate.year &&
                  m.scheduledAt.month == _selectedDate.month &&
                  m.scheduledAt.day == _selectedDate.day;
            }).toList()
              ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

            if (matches.isEmpty) {
              return _EmptyState(
                icon: Icons.event_busy,
                title: 'Aucun match ce jour',
                subtitle: 'Sélectionnez une autre date',
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: matches.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final match = matches[index];
                return UpcomingMatchCard(
                  match: match,
                  homeTeam: widget.state.teamById(match.homeTeamId),
                  awayTeam: widget.state.teamById(match.awayTeamId),
                  onTap: () => _navigateToMatchDetail(context, match.id),
                );
              },
            );
          }),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏆 TAB 3 : CLASSEMENTS PAR GROUPE
// ═══════════════════════════════════════════════════════════════════════════

class _GroupsTab extends StatelessWidget {
  final AfconState state;
  const _GroupsTab({required this.state});

  @override
  Widget build(BuildContext context) {
    if (state.groupsByLetter.isEmpty) {
      return const _LoadingState();
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.75,
      ),
      itemCount: state.groupsByLetter.length,
      itemBuilder: (context, index) {
        final letter = GroupLetter.values[index];
        final standings = state.groupStandings(letter);
        return _GroupCard(
          letter: letter,
          teams: standings,
          color: AfconTheme.groupColors[index % AfconTheme.groupColors.length],
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => GroupStandingsPage(letter: letter),
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚽ TAB 4 : TOP BUTEURS
// ═══════════════════════════════════════════════════════════════════════════

class _TopScorersTab extends ConsumerWidget {
  const _TopScorersTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(afconNotifierProvider);
    final players = state.playersById.values.toList()
      ..sort((a, b) => b.goals.compareTo(a.goals));

    if (players.isEmpty) {
      return const _LoadingState();
    }

    return const TopScorersWidget(); // Widget dédié réutilisable
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📰 TAB 5 : NEWS
// ═══════════════════════════════════════════════════════════════════════════

class _NewsTab extends StatelessWidget {
  const _NewsTab();

  @override
  Widget build(BuildContext context) {
    // Simulé - à brancher sur le provider news
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _BreakingNewsCard(),
        const SizedBox(height: 16),
        _SectionHeader(title: 'À la une'),
        const SizedBox(height: 12),
        const NewsCarouselWidget(),
        const SizedBox(height: 20),
        _SectionHeader(title: 'Dernières actualités'),
        const SizedBox(height: 12),
        ...List.generate(5, (i) => const _NewsListItem()),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧩 WIDGETS COMPOSANTS
// ═══════════════════════════════════════════════════════════════════════════

class _CountdownWidget extends StatelessWidget {
  const _CountdownWidget();

  @override
  Widget build(BuildContext context) {
    // Prochain match phare
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AfconTheme.primaryGold.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AfconTheme.primaryGold.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer, color: AfconTheme.primaryGold, size: 14),
          const SizedBox(width: 6),
          Text(
            'Finale : 15 Juillet 2027',
            style: TextStyle(
              color: AfconTheme.primaryGold,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedSearchButton extends StatelessWidget {
  final VoidCallback onTap;
  const _AnimatedSearchButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.search, color: Colors.white, size: 26),
      onPressed: onTap,
      tooltip: 'Rechercher',
    );
  }
}

class _LiveBanner extends StatelessWidget {
  final int count;
  const _LiveBanner({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AfconTheme.liveRed.withOpacity(0.15),
            AfconTheme.liveRed.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AfconTheme.liveRed.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: const BoxDecoration(
              color: AfconTheme.liveRed,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '$count match${count > 1 ? 's' : ''} en direct',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const Spacer(),
          const Text(
            'Mise à jour auto',
            style: TextStyle(color: Colors.white54, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? actionText;
  final VoidCallback? onTap;

  const _SectionHeader({required this.title, this.actionText, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const Spacer(),
        if (actionText != null)
          TextButton(
            onPressed: onTap,
            child: Text(
              actionText!,
              style: TextStyle(color: AfconTheme.primaryGold),
            ),
          ),
      ],
    );
  }
}

class _GroupCard extends StatelessWidget {
  final GroupLetter letter;
  final List<AfconTeam> teams;
  final Color color;
  final VoidCallback onTap;

  const _GroupCard({
    required this.letter,
    required this.teams,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color.withOpacity(0.3), color.withOpacity(0.1)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    letter.displayName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...teams.take(3).map((team) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Text(
                      team.country.flagEmoji,
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        team.shortName,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${team.points} pts',
                      style: TextStyle(
                        color: AfconTheme.primaryGold,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Icon(
                Icons.arrow_forward_ios,
                size: 14,
                color: Colors.white54,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DatePickerStrip extends StatelessWidget {
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;

  const _DatePickerStrip({required this.selectedDate, required this.onDateSelected});

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final dates = List.generate(14, (i) => today.add(Duration(days: i - 3)));

    return Container(
      height: 80,
      color: AfconTheme.midnightBlack,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: dates.length,
        itemBuilder: (context, index) {
          final date = dates[index];
          final isSelected = date.year == selectedDate.year &&
              date.month == selectedDate.month &&
              date.day == selectedDate.day;
          final isToday = date.year == today.year &&
              date.month == today.month &&
              date.day == today.day;

          return GestureDetector(
            onTap: () => onDateSelected(date),
            child: Container(
              width: 60,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: isSelected ? AfconTheme.primaryGold : Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: isToday && !isSelected
                    ? Border.all(color: AfconTheme.primaryGold, width: 2)
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    isToday ? 'AUJ' : DateFormat('EEE', 'fr_FR').format(date).toUpperCase(),
                    style: TextStyle(
                      color: isSelected ? AfconTheme.midnightBlack : Colors.white54,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${date.day}',
                    style: TextStyle(
                      color: isSelected ? AfconTheme.midnightBlack : Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    DateFormat('MMM', 'fr_FR').format(date).substring(0, 3),
                    style: TextStyle(
                      color: isSelected ? AfconTheme.midnightBlack : Colors.white54,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BreakingNewsCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE30613), Color(0xFFB8050F)],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              'FLASH',
              style: TextStyle(
                color: Color(0xFFE30613),
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Les Léopards de la RDC se qualifient pour les quarts !',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NewsListItem extends StatelessWidget {
  const _NewsListItem();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white12,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Analyse tactique : le 4-3-3 des Pharaons',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  'Il y a 2h • 5 min de lecture',
                  style: TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: AfconTheme.primaryGold),
          const SizedBox(height: 16),
          const Text(
            'Chargement des données...',
            style: TextStyle(color: Colors.white54),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyState({required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.white24),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(subtitle, style: const TextStyle(color: Colors.white54)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔍 BOTTOM SHEET DE RECHERCHE (Optimisé & Sécurisé)
// ═══════════════════════════════════════════════════════════════════════════

class _AfconSearchSheet extends ConsumerStatefulWidget {
  const _AfconSearchSheet();

  @override
  ConsumerState<_AfconSearchSheet> createState() => _AfconSearchSheetState();
}

class _AfconSearchSheetState extends ConsumerState<_AfconSearchSheet> {
  final _controller = TextEditingController();
  List<dynamic> _results = [];
  bool _isSearching = false;
  Timer? _debounce;

  @override
  void dispose() {
    _controller.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearch(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      if (query.length < 2) {
        setState(() => _results = []);
        return;
      }
      setState(() => _isSearching = true);
      final results = await ref.read(afconNotifierProvider.notifier).search(query);
      if (mounted) {
        setState(() {
          _results = results;
          _isSearching = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: AfconTheme.midnightBlack,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Barre de recherche
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _controller,
              onChanged: _onSearch,
              autofocus: true,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Équipes, joueurs, matchs...',
                hintStyle: const TextStyle(color: Colors.white38),
                prefixIcon: const Icon(Icons.search, color: AfconTheme.primaryGold),
                suffixIcon: _isSearching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : _controller.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.white54),
                            onPressed: () {
                              _controller.clear();
                              setState(() => _results = []);
                            },
                          )
                        : null,
                filled: true,
                fillColor: Colors.white.withOpacity(0.08),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          // Résultats
          Expanded(
            child: _results.isEmpty
                ? Center(
                    child: Text(
                      _controller.text.isEmpty
                          ? 'Rechercher une équipe, joueur ou match'
                          : 'Aucun résultat',
                      style: const TextStyle(color: Colors.white38),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _results.length,
                    separatorBuilder: (_, __) => const Divider(color: Colors.white12),
                    itemBuilder: (context, index) => _SearchResultTile(
                      result: _results[index],
                      onTap: () => Navigator.pop(context),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  final dynamic result;
  final VoidCallback onTap;

  const _SearchResultTile({required this.result, required this.onTap});

  @override
  Widget build(BuildContext context) {
    String title = '';
    String subtitle = '';
    IconData icon = Icons.circle;

    if (result is AfconTeam) {
      final team = result as AfconTeam;
      title = '${team.country.flagEmoji} ${team.name}';
      subtitle = 'Équipe nationale';
      icon = Icons.flag;
    } else if (result is AfconPlayer) {
      final player = result as AfconPlayer;
      title = player.fullName;
      subtitle = '${player.position.name} • #${player.jerseyNumber}';
      icon = Icons.person;
    } else if (result is AfconMatch) {
      final match = result as AfconMatch;
      title = '${match.displayScore}';
      subtitle = DateFormat('dd MMM yyyy', 'fr_FR').format(match.scheduledAt);
      icon = Icons.sports_soccer;
    }

    return ListTile(
      leading: Icon(icon, color: AfconTheme.primaryGold),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      subtitle: Text(subtitle, style: const TextStyle(color: Colors.white54)),
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔧 HELPERS & NAVIGATION
// ═══════════════════════════════════════════════════════════════════════════

void _navigateToMatchDetail(BuildContext context, String matchId) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => MatchDetailPage(matchId: matchId),
    ),
  );
}

class _SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar _tabBar;
  _SliverTabBarDelegate(this._tabBar);

  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: AfconTheme.midnightBlack,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(covariant _SliverTabBarDelegate oldDelegate) => false;
}
