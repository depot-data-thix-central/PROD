// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/afcon_home_page.dart
// 🏠 HUB CAN 2027 « THIX HUB — PAMOJA » — fidèle maquette (light)
// ─ Header navy + SOS · Hero PAMOJA · Pays hôtes · Alerte · Match du jour
// ─ Services Essentiels · Fan Zone (pronostics RÉELS) · Traducteur
// ─ Zéro Timer local : le notifier gère déjà la loop live 15s
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';

import '../core/afcon_hub_theme.dart';
import '../models/afcon_models.dart';
import '../providers/afcon_match_provider.dart';
import '../providers/afcon_news_provider.dart';
import 'afcon_matches_page.dart' show AfconSearchSheet;
import 'matches/match_detail_page.dart';
import 'matches/match_schedule_page.dart';
import 'news/afcon_news_detail_page.dart';
import 'stadiums/stadium_map_page.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🏠 PAGE
// ═══════════════════════════════════════════════════════════════════════════

class AfconHomePage extends ConsumerStatefulWidget {
  const AfconHomePage({
    super.key,
    this.onOpenSos,
    this.onOpenTranslator,
    this.onOpenDiscover,
  });

  /// Callbacks pour le shell (bottom nav) — sinon fallback « bientôt disponible ».
  final VoidCallback? onOpenSos;
  final VoidCallback? onOpenTranslator;
  final VoidCallback? onOpenDiscover;

  @override
  ConsumerState<AfconHomePage> createState() => _AfconHomePageState();
}

class _AfconHomePageState extends ConsumerState<AfconHomePage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _livePulse = AnimationController(
    duration: const Duration(milliseconds: 1200),
    vsync: this,
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(
      () => ref.read(afconNotifierProvider.notifier).ensureLoaded(),
    );
    // Si ton AfconNewsNotifier expose ensureLoaded()/initialize(), appelle-le ici.
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _livePulse.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final notifier = ref.read(afconNotifierProvider.notifier);
    if (state == AppLifecycleState.paused) {
      notifier.stopLiveRefresh(); // 🔋 économie data/batterie en background
    } else if (state == AppLifecycleState.resumed) {
      notifier.resumeLiveRefresh();
      notifier.refreshMatches();
    }
  }

  // ─── Navigation helpers ───

  void _push(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  void _openMatch(String id) => _push(MatchDetailPage(matchId: id));
  void _openSchedule({String? teamId}) =>
      _push(MatchSchedulePage(initialTeamId: teamId));
  void _openNews(AfconNews news) => _push(AfconNewsDetailPage(news: news));

  void _comingSoon(String name) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('🚧 $name — bientôt disponible')),
    );
  }

  // ✅ FIX void : un VoidCallback retourne void → jamais de `??` dessus.
  void _openSos() {
    final cb = widget.onOpenSos;
    if (cb != null) {
      cb();
    } else {
      _comingSoon('SOS');
    }
  }

  void _openMedical() {
    final cb = widget.onOpenSos;
    if (cb != null) {
      cb();
    } else {
      _comingSoon('Centre Médical & Urgences');
    }
  }

  void _openTranslator() {
    final cb = widget.onOpenTranslator;
    if (cb != null) {
      cb();
    } else {
      _comingSoon('Traducteur');
    }
  }

  void _showSearch() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AfconSearchSheet(),
    );
  }

  // ─── Match du jour : live > à venir aujourd'hui > joué aujourd'hui > prochain ───

  AfconMatch? _pickMatchOfDay(AfconState state) {
    final now = DateTime.now();
    bool sameDay(DateTime d) =>
        d.year == now.year && d.month == now.month && d.day == now.day;

    final today = state.matches.where((m) => sameDay(m.scheduledAt)).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

    final live = today.where((m) => m.status.isLive);
    if (live.isNotEmpty) return live.first;
    final next = today.where((m) => m.status == MatchStatus.upcoming);
    if (next.isNotEmpty) return next.first;
    if (today.isNotEmpty) return today.last;
    if (state.upcomingMatches.isNotEmpty) return state.upcomingMatches.first;
    return null;
  }

  // ═════════════════════════════════════════════════════════════════════
  // BUILD
  // ═════════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(afconNotifierProvider);
    final unread = ref.watch(afconNewsUnreadCountProvider);
    final breaking = ref.watch(afconBreakingNewsProvider);
    final match = _pickMatchOfDay(state);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AfconHub.background,
        body: RefreshIndicator(
          color: AfconHub.goldDeep,
          onRefresh: () =>
              ref.read(afconNotifierProvider.notifier).refreshMatches(),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              _buildAppBar(unread),
              SliverToBoxAdapter(child: _HeroSection(state: state)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (state.errorMessage != null) ...[
                        _ErrorBanner(
                          message: state.errorMessage!,
                          onDismiss: () => ref
                              .read(afconNotifierProvider.notifier)
                              .clearError(),
                        ),
                        const SizedBox(height: 12),
                      ],
                      _AlertBanner(
                        news: breaking.isNotEmpty ? breaking.first : null,
                        onTap: () => breaking.isNotEmpty
                            ? _openNews(breaking.first)
                            : _showAboutSheet(state),
                      ),
                      const SizedBox(height: 22),
                      const _SectionTitle('Match du Jour'),
                      const SizedBox(height: 12),
                      _MatchOfDayCard(
                        state: state,
                        match: match,
                        livePulse: _livePulse,
                        onOpen: _openMatch,
                        onOpenSchedule: _openSchedule,
                      ),
                      const SizedBox(height: 22),
                      _ServicesGrid(
                        onMatchs: _openSchedule,
                        onNavette: () => _push(const StadiumMapPage()),
                        onMedical: _openMedical, // ✅ FIX void
                        onAlertInfo: _showNewsSheet,
                        comingSoon: _comingSoon,
                      ),
                      const SizedBox(height: 16),
                      _FanZoneBanner(
                        onPronostics: () => _showPredictionSheet(state),
                        comingSoon: _comingSoon,
                      ),
                      const SizedBox(height: 16),
                      _TranslatorBar(
                        onTap: _openTranslator, // ✅ FIX void
                      ),
                      const SizedBox(height: 110), // place pour la bottom nav
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🎨 HEADER NAVY (menu · logo THIX HUB · search · cloche · SOS)
  // ═════════════════════════════════════════════════════════════════════

  SliverAppBar _buildAppBar(int unread) {
    return SliverAppBar(
      pinned: true,
      elevation: 0,
      toolbarHeight: 64,
      backgroundColor: AfconHub.navy,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      titleSpacing: 0,
      leading: IconButton(
        icon: const Icon(Icons.menu, color: Colors.white, size: 24),
        onPressed: () {
          final scaffold = Scaffold.of(context);
          if (scaffold.hasDrawer) {
            scaffold.openDrawer();
          } else {
            _comingSoon('Menu');
          }
        },
      ),
      title: Row(
        children: [
          Image.asset(
            'assets/images/afcon/thix_hub_logo.png',
            height: 30,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.hub_rounded,
              color: AfconHub.gold,
              size: 28,
            ),
          ),
          const SizedBox(width: 8),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'THIX HUB',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  letterSpacing: 0.5,
                ),
              ),
              Text(
                'PAMOJA | KE - TZ - UG',
                style: TextStyle(
                  color: AfconHub.gold,
                  fontWeight: FontWeight.w700,
                  fontSize: 8.5,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          constraints: const BoxConstraints.tightFor(width: 36, height: 36),
          padding: EdgeInsets.zero,
          icon: const Icon(Icons.search, color: Colors.white, size: 23),
          onPressed: _showSearch,
        ),
        Badge(
          isLabelVisible: unread > 0,
          label: Text('${unread > 99 ? '99+' : unread}'),
          backgroundColor: AfconHub.sosRed,
          child: IconButton(
            constraints: const BoxConstraints.tightFor(width: 36, height: 36),
            padding: EdgeInsets.zero,
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: Colors.white,
              size: 23,
            ),
            onPressed: _showNewsSheet,
          ),
        ),
        const SizedBox(width: 6),
        Material(
          color: AfconHub.sosRed,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: _openSos, // ✅ FIX void
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: Colors.white, size: 15),
                  SizedBox(width: 4),
                  Text(
                    'SOS',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // 📰 SHEET ALERT INFO / ACTUALITÉS (données réelles)
  // ═════════════════════════════════════════════════════════════════════

  void _showNewsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Consumer(
          builder: (context, ref, _) {
            final news = ref.watch(afconVisibleNewsProvider);
            return Column(
              children: [
                const _SheetHandle(),
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: Row(
                    children: [
                      Icon(Icons.campaign, color: AfconHub.goldDeep),
                      SizedBox(width: 8),
                      Text(
                        'Alert Info & Actualités',
                        style: TextStyle(
                          color: AfconHub.textDark,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: news.isEmpty
                      ? const Center(
                          child: Text(
                            'Aucune actualité publiée pour le moment',
                            style: TextStyle(color: AfconHub.textMuted),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: news.length,
                          separatorBuilder: (_, __) =>
                              const Divider(color: AfconHub.outline),
                          itemBuilder: (_, i) {
                            final n = news[i];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                n.isBreakingNews
                                    ? Icons.flash_on
                                    : Icons.article_outlined,
                                color: n.isBreakingNews
                                    ? AfconHub.liveRed
                                    : AfconHub.goldDeep,
                              ),
                              title: Text(
                                n.sanitizedTitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AfconHub.textDark,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${_relativeTime(n.publishedAt)} • '
                                '${n.readingTimeMinutes} min de lecture',
                                style: const TextStyle(
                                  color: AfconHub.textFaint,
                                  fontSize: 11,
                                ),
                              ),
                              onTap: () {
                                Navigator.of(sheetContext).pop();
                                _openNews(n);
                              },
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // ℹ️ SHEET « EN SAVOIR PLUS »
  // ═════════════════════════════════════════════════════════════════════

  void _showAboutSheet(AfconState state) {
    final teams =
        state.teamsById.isEmpty ? '24' : '${state.teamsById.length}';
    final stadiums = state.stadiumsById.isEmpty
        ? '—'
        : '${state.stadiumsById.length}';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _SheetHandle(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '${AfconTournament.edition} — ${AfconTournament.slogan}',
                      style: TextStyle(
                        color: AfconHub.textDark,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      AfconTournament.tagline,
                      style: TextStyle(
                        color: AfconHub.goldDeep,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _AboutStat(value: teams, label: 'Équipes'),
                        _AboutStat(value: '3', label: 'Pays hôtes'),
                        _AboutStat(value: stadiums, label: 'Stades'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      '🇰🇪 Kenya  •  🇹🇿 Tanzanie  •  🇺🇬 Ouganda\n'
                      '📅 ${AfconTournament.datesLabel}\n'
                      '« Pamoja » signifie « Ensemble » en swahili.',
                      style: TextStyle(
                        color: AfconHub.textMuted,
                        fontSize: 13,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AfconHub.gold,
                          foregroundColor: AfconHub.navy,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _openSchedule();
                        },
                        icon: const Icon(Icons.calendar_month, size: 18),
                        label: const Text(
                          'Voir le calendrier complet',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🎯 SHEET PRONOSTIC (branché sur submitPrediction — VRAIE feature)
  // ═════════════════════════════════════════════════════════════════════

  void _showPredictionSheet(AfconState state) {
    AfconMatch? match;
    final day = _pickMatchOfDay(state);
    if (day != null && day.status.isPlayable) {
      match = day;
    } else {
      for (final m in state.upcomingMatches) {
        if (m.status.isPlayable) {
          match = m;
          break;
        }
      }
    }
    if (match == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aucun match ouvert aux pronostics pour le moment'),
        ),
      );
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PredictionSheet(
        match: match!,
        home: state.teamById(match.homeTeamId),
        away: state.teamById(match.awayTeamId),
      ),
    );
  }
}
// ═══════════════════════════════════════════════════════════════════════════
// 🖼️ HERO + PAYS HÔTES (chevauchement comme la maquette)
// ═══════════════════════════════════════════════════════════════════════════

class _HeroSection extends ConsumerWidget {
  final AfconState state;
  const _HeroSection({required this.state});

  static const Map<AfconCountry, String> _hostIso = {
    AfconCountry.tanzania: 'tz',
    AfconCountry.kenya: 'ke',
    AfconCountry.uganda: 'ug',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 330,
      child: Stack(
        children: [
          // ─── Fond hero ───
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 288,
            child: Container(
              decoration: const BoxDecoration(gradient: AfconHub.hero),
              child: Stack(
                children: [
                  // Image d'ambiance optionnelle (fallback : dégradé seul)
                  Positioned.fill(
                    child: Opacity(
                      opacity: 0.35,
                      child: Image.asset(
                        'assets/images/afcon/hero_pamoja.jpg',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const SizedBox.shrink(),
                      ),
                    ),
                  ),
                  // Motifs dorés
                  Positioned(
                    right: -30,
                    top: -20,
                    child: Icon(
                      Icons.sports_soccer,
                      size: 150,
                      color: AfconHub.gold.withOpacity(0.07),
                    ),
                  ),
                  Positioned(
                    left: -25,
                    bottom: 30,
                    child: Icon(
                      Icons.emoji_events,
                      size: 120,
                      color: AfconHub.gold.withOpacity(0.06),
                    ),
                  ),
                  // Contenu
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 60),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _CafBadge(),
                            const SizedBox(width: 14),
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: const [
                                    Text(
                                      'AFCON 2027',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 30,
                                        fontWeight: FontWeight.w900,
                                        fontStyle: FontStyle.italic,
                                        height: 1.05,
                                      ),
                                    ),
                                    Text(
                                      'PAMOJA',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 30,
                                        fontWeight: FontWeight.w900,
                                        fontStyle: FontStyle.italic,
                                        height: 1.05,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          AfconTournament.tagline,
                          style: TextStyle(
                            color: AfconHub.gold,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          '${AfconTournament.datesLabel} • ${AfconTournament.subtitle}',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AfconHub.gold,
                                foregroundColor: AfconHub.navy,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                textStyle: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                              onPressed: () => _about(context, ref),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('En savoir plus'),
                                  SizedBox(width: 2),
                                  Icon(Icons.chevron_right, size: 17),
                                ],
                              ),
                            ),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white70),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                textStyle: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                              onPressed: () => _about(context, ref),
                              child: const Text('Pamoja - Ensemble'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // ─── Carte pays hôtes (chevauche le hero) ───
          Positioned(
            left: 16,
            right: 16,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: AfconHub.navyCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.08)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33071530),
                    blurRadius: 16,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final entry in _hostIso.entries)
                    _HostFlag(
                      country: entry.key,
                      iso: entry.value,
                      onTap: () {
                        // Ouvre le calendrier filtré sur la sélection hôte
                        AfconTeam? hostTeam;
                        for (final t in state.teamsById.values) {
                          if (t.country == entry.key) {
                            hostTeam = t;
                            break;
                          }
                        }
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MatchSchedulePage(
                              initialTeamId: hostTeam?.id,
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _about(BuildContext context, WidgetRef ref) {
    final home = context.findAncestorStateOfType<_AfconHomePageState>();
    home?._showAboutSheet(ref.read(afconNotifierProvider));
  }
}

/// Logo CAN — asset officiel si présent, sinon badge dessiné (aucun crash).
class _CafBadge extends StatelessWidget {
  const _CafBadge();

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/afcon/caf_can2027.png',
      height: 96,
      errorBuilder: (_, __, ___) => Container(
        width: 78,
        height: 96,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.emoji_events, color: AfconHub.iconGreen, size: 28),
            SizedBox(height: 3),
            Text(
              'CAN',
              style: TextStyle(
                color: AfconHub.iconGreen,
                fontWeight: FontWeight.w900,
                fontSize: 15,
              ),
            ),
            Text(
              '27',
              style: TextStyle(
                color: AfconHub.goldDeep,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
            Text(
              'KE·TZ·UG',
              style: TextStyle(
                color: AfconHub.textMuted,
                fontSize: 7,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HostFlag extends StatelessWidget {
  final AfconCountry country;
  final String iso;
  final VoidCallback onTap;

  const _HostFlag({
    required this.country,
    required this.iso,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: CachedNetworkImage(
                imageUrl: 'https://flagcdn.com/w160/$iso.png',
                width: 54,
                height: 36,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  width: 54,
                  height: 36,
                  color: Colors.white12,
                ),
                errorWidget: (_, __, ___) => SizedBox(
                  width: 54,
                  height: 36,
                  child: Center(
                    child: Text(
                      country.flagEmoji,
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              country.label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📢 BANDEAU ALERT INFO
// ═══════════════════════════════════════════════════════════════════════════

class _AlertBanner extends StatelessWidget {
  final AfconNews? news;
  final VoidCallback onTap;

  const _AlertBanner({required this.news, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final message = news?.sanitizedTitle ??
        'Les billets AFCON 2027 sont disponibles dès le 15 avril 2027.';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: AfconHub.alert,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.35),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.campaign,
              color: AfconHub.alertButton,
              size: 24,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Alert Info',
                      style: TextStyle(
                        color: AfconHub.textDark,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: AfconHub.liveRed,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AfconHub.alertText,
                    fontSize: 11.5,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: AfconHub.alertButton,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onTap,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Text(
                      'Voir plus',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Icon(Icons.chevron_right, color: Colors.white, size: 15),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚽ MATCH DU JOUR
// ═══════════════════════════════════════════════════════════════════════════

class _MatchOfDayCard extends StatelessWidget {
  final AfconState state;
  final AfconMatch? match;
  final AnimationController livePulse;
  final void Function(String matchId) onOpen;
  final VoidCallback onOpenSchedule;

  const _MatchOfDayCard({
    required this.state,
    required this.match,
    required this.livePulse,
    required this.onOpen,
    required this.onOpenSchedule,
  });

  String _dayLabel(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    if (day == today) return 'Aujourd\'hui';
    if (day == today.add(const Duration(days: 1))) return 'Demain';
    return DateFormat('EEE d MMM', 'fr_FR').format(d);
  }

  @override
  Widget build(BuildContext context) {
    if (match == null) {
      if (state.isLoading && state.matches.isEmpty) {
        return Container(
          height: 168,
          decoration: AfconHub.cardDecoration(),
          child: const Center(
            child: CircularProgressIndicator(color: AfconHub.goldDeep),
          ),
        );
      }
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: AfconHub.cardDecoration(),
        child: Column(
          children: [
            const Icon(Icons.event_available,
                color: AfconHub.textFaint, size: 36),
            const SizedBox(height: 10),
            const Text(
              'Programme en cours de publication',
              style: TextStyle(
                color: AfconHub.textDark,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onOpenSchedule,
              style: OutlinedButton.styleFrom(
                foregroundColor: AfconHub.navy,
                side: const BorderSide(color: AfconHub.outline),
              ),
              child: const Text('Voir le calendrier'),
            ),
          ],
        ),
      );
    }

    final m = match!;
    final home = state.teamById(m.homeTeamId);
    final away = state.teamById(m.awayTeamId);
    final stadium = state.stadiumById(m.stadiumId);
    final isLive = m.status.isLive;
    final isFinished = m.status.isCompleted;
    final time = DateFormat('HH:mm').format(m.scheduledAt);
    final venue = stadium != null
        ? '${stadium.name}, ${stadium.city}'
        : 'Stade à confirmer';

    return InkWell(
      onTap: () => onOpen(m.id),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: AfconHub.cardDecoration(),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
              child: Row(
                children: [
                  Expanded(child: _TeamColumn(team: home)),
                  Column(
                    children: [
                      if (isLive) ...[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedBuilder(
                              animation: livePulse,
                              builder: (_, __) => Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: AfconHub.liveRed.withOpacity(
                                    0.4 + livePulse.value * 0.6,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'LIVE',
                              style: TextStyle(
                                color: AfconHub.liveRed,
                                fontWeight: FontWeight.w900,
                                fontSize: 17,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          m.displayScore,
                          style: const TextStyle(
                            color: AfconHub.textDark,
                            fontWeight: FontWeight.w900,
                            fontSize: 20,
                          ),
                        ),
                        Text(
                          "${m.currentMinute ?? 0}'",
                          style: const TextStyle(
                            color: AfconHub.liveRed,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ] else if (isFinished) ...[
                        Text(
                          m.displayScore,
                          style: const TextStyle(
                            color: AfconHub.textDark,
                            fontWeight: FontWeight.w900,
                            fontSize: 22,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Terminé',
                          style: TextStyle(
                            color: AfconHub.success,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ] else ...[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.schedule,
                                color: AfconHub.textFaint, size: 17),
                            SizedBox(width: 6),
                            Text(
                              'VS',
                              style: TextStyle(
                                color: AfconHub.goldDeep,
                                fontWeight: FontWeight.w900,
                                fontStyle: FontStyle.italic,
                                fontSize: 26,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          time,
                          style: const TextStyle(
                            color: AfconHub.textMuted,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                  Expanded(child: _TeamColumn(team: away)),
                ],
              ),
            ),
            const Divider(height: 1, color: AfconHub.outline),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 10, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_dayLabel(m.scheduledAt)} • $time '
                      '${AfconTournament.timeZone} • $venue',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AfconHub.textMuted,
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: isLive ? AfconHub.liveRed : AfconHub.navy,
                    borderRadius: BorderRadius.circular(22),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () => onOpen(m.id),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 13, vertical: 9),
                        child: Row(
                          children: [
                            Text(
                              isFinished ? 'Voir le match' : 'Suivre en direct',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.play_circle_fill,
                              color: Colors.white,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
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

class _TeamColumn extends StatelessWidget {
  final AfconTeam? team;
  const _TeamColumn({required this.team});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _TeamFlagCircle(team: team, size: 56),
        const SizedBox(height: 8),
        Text(
          (team?.shortName ?? '—').toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AfconHub.textDark,
            fontWeight: FontWeight.w800,
            fontSize: 12.5,
          ),
        ),
      ],
    );
  }
}

class _TeamFlagCircle extends StatelessWidget {
  final AfconTeam? team;
  final double size;
  const _TeamFlagCircle({required this.team, required this.size});

  @override
  Widget build(BuildContext context) {
    final emoji = Text(
      team?.country.flagEmoji ?? '🏳️',
      style: TextStyle(fontSize: size * 0.45),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: AfconHub.outline, width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0x0F101828), blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: ClipOval(
        child: (team != null && team!.flagUrl.isNotEmpty)
            ? CachedNetworkImage(
                imageUrl: team!.flagUrl,
                fit: BoxFit.cover,
                placeholder: (_, __) => Center(child: emoji),
                errorWidget: (_, __, ___) => Center(child: emoji),
              )
            : Center(child: emoji),
      ),
    );
  }
}
// ═══════════════════════════════════════════════════════════════════════════
// 🧩 SERVICES ESSENTIELS
// ═══════════════════════════════════════════════════════════════════════════

class _ServicesGrid extends StatelessWidget {
  final VoidCallback onMatchs;
  final VoidCallback onNavette;
  final VoidCallback onMedical;
  final VoidCallback onAlertInfo;
  final void Function(String) comingSoon;

  const _ServicesGrid({
    required this.onMatchs,
    required this.onNavette,
    required this.onMedical,
    required this.onAlertInfo,
    required this.comingSoon,
  });

  @override
  Widget build(BuildContext context) {
    final services = <_Service>[
      _Service(Icons.sports_soccer, AfconHub.iconBlue, AfconHub.tileBlue,
          'Matchs & Calendrier', 'Résultats & programme', onMatchs),
      // TODO: brancher thix_reservation (hôtels partenaires)
      _Service(Icons.apartment, AfconHub.iconTeal, AfconHub.tileMint,
          'Logement & Hôtels', 'Partenaires officiels',
          () => comingSoon('Logement & Hôtels')),
      _Service(Icons.directions_bus_filled, AfconHub.iconOrange,
          AfconHub.tileCream, 'Navette & Itinéraire', 'Stades & transports',
          onNavette),
      // TODO: brancher mon_pays (tourisme)
      _Service(Icons.park, AfconHub.iconGreen, AfconHub.tileGreen,
          'Guide Tourisme', 'Safaris & Visites',
          () => comingSoon('Guide Tourisme')),
      // TODO: brancher thix_sante / thix_sos
      _Service(Icons.medical_services, AfconHub.iconRed, AfconHub.tileRed,
          'Centre Médical & Urgences', '', onMedical),
      // TODO: brancher thix_market (restaurants)
      _Service(Icons.restaurant, AfconHub.iconBrown, AfconHub.tileYellow,
          'Restaurants & Gastronomie', '',
          () => comingSoon('Restaurants & Gastronomie')),
      // TODO: brancher thix_market (boutique officielle)
      _Service(Icons.shopping_bag, AfconHub.iconPurple, AfconHub.tilePurple,
          'AFCOM Shop', 'Produits officiels', () => comingSoon('AFCOM Shop')),
      _Service(Icons.info, AfconHub.iconBlue, AfconHub.tileSky,
          'Alert Info', 'Informations officielles', onAlertInfo),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AfconHub.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Services Essentiels',
            style: TextStyle(
              color: AfconHub.textDark,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Tout en un, pensé pour vous',
            style: TextStyle(color: AfconHub.textMuted, fontSize: 12.5),
          ),
          const SizedBox(height: 14),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.88,
            children: [for (final s in services) _ServiceTile(service: s)],
          ),
        ],
      ),
    );
  }
}

class _Service {
  final IconData icon;
  final Color iconColor;
  final Color bg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _Service(this.icon, this.iconColor, this.bg, this.title, this.subtitle,
      this.onTap);
}

class _ServiceTile extends StatelessWidget {
  final _Service service;
  const _ServiceTile({required this.service});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: service.bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: service.onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(service.icon, color: service.iconColor, size: 27),
              const SizedBox(height: 8),
              Text(
                service.title,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AfconHub.textDark,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                ),
              ),
              if (service.subtitle.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  service.subtitle,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AfconHub.textMuted,
                    fontSize: 9,
                    height: 1.15,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 💜 FAN ZONE
// ═══════════════════════════════════════════════════════════════════════════

class _FanZoneBanner extends StatelessWidget {
  final VoidCallback onPronostics;
  final void Function(String) comingSoon;

  const _FanZoneBanner({
    required this.onPronostics,
    required this.comingSoon,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => comingSoon('Fan Zone'),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: AfconHub.fanZone,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.groups, color: Colors.white, size: 26),
                  const SizedBox(width: 10),
                  const Text(
                    'Fan Zone',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Communauté • Fun',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Spacer(),
                  const Icon(Icons.chevron_right, color: Colors.white),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Rejoignez les supporters',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Challenges, pronostics, jeux & photos live',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.75),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _FanChip(
                    icon: Icons.emoji_events,
                    label: 'Pronostics',
                    onTap: onPronostics,
                  ),
                  _FanChip(
                    icon: Icons.photo_camera,
                    label: 'Photos des fans',
                    onTap: () => comingSoon('Photos des fans'),
                  ),
                  _FanChip(
                    icon: Icons.chat_bubble,
                    label: 'Chat supporters',
                    onTap: () => comingSoon('Chat supporters'),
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

class _FanChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _FanChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withOpacity(0.16),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 13),
              const SizedBox(width: 5),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎙️ BARRE TRADUCTEUR
// ═══════════════════════════════════════════════════════════════════════════

class _TranslatorBar extends StatelessWidget {
  final VoidCallback onTap;
  const _TranslatorBar({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AfconHub.tileSky,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              const _MicButton(),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  children: [
                    Text(
                      'Traducteur',
                      style: TextStyle(
                        color: AfconHub.textDark,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Traduction en direct — 45 langues • Parlez ou tapez',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AfconHub.textMuted,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const _MicButton(),
            ],
          ),
        ),
      ),
    );
  }
}

class _MicButton extends StatelessWidget {
  const _MicButton();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(
        color: AfconHub.blue,
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.mic, color: Colors.white, size: 20),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎯 SHEET PRONOSTIC — submitPrediction() RÉEL
// ═══════════════════════════════════════════════════════════════════════════

class _PredictionSheet extends ConsumerStatefulWidget {
  final AfconMatch match;
  final AfconTeam? home;
  final AfconTeam? away;

  const _PredictionSheet({
    required this.match,
    required this.home,
    required this.away,
  });

  @override
  ConsumerState<_PredictionSheet> createState() => _PredictionSheetState();
}

class _PredictionSheetState extends ConsumerState<_PredictionSheet> {
  int _home = 0;
  int _away = 0;
  bool _sending = false;

  Future<void> _submit() async {
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    setState(() => _sending = true);
    try {
      await ref.read(afconNotifierProvider.notifier).submitPrediction(
            matchId: widget.match.id,
            homeScore: _home,
            awayScore: _away,
          );
      if (!mounted) return;
      nav.pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('✅ Pronostic enregistré. Bonne chance !')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      messenger.showSnackBar(
        SnackBar(content: Text('Erreur : $e')),
      );
    }
  }

  Widget _stepper({
    required AfconTeam? team,
    required int value,
    required ValueChanged<int> onChanged,
  }) {
    return Column(
      children: [
        _TeamFlagCircle(team: team, size: 46),
        const SizedBox(height: 6),
        Text(
          team?.shortName ?? '—',
          style: const TextStyle(
            color: AfconHub.textDark,
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: value > 0 ? () => onChanged(value - 1) : null,
              icon: const Icon(Icons.remove_circle_outline),
              color: AfconHub.goldDeep,
            ),
            Text(
              '$value',
              style: const TextStyle(
                color: AfconHub.textDark,
                fontSize: 26,
                fontWeight: FontWeight.w900,
              ),
            ),
            IconButton(
              onPressed: value < 20 ? () => onChanged(value + 1) : null,
              icon: const Icon(Icons.add_circle_outline),
              color: AfconHub.goldDeep,
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _SheetHandle(),
              const Text(
                '🎯 Mon pronostic',
                style: TextStyle(
                  color: AfconHub.textDark,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                DateFormat('EEE d MMM • HH:mm', 'fr_FR')
                    .format(widget.match.scheduledAt),
                style: const TextStyle(
                  color: AfconHub.textMuted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _stepper(
                      team: widget.home,
                      value: _home,
                      onChanged: (v) => setState(() => _home = v),
                    ),
                  ),
                  const Text(
                    'VS',
                    style: TextStyle(
                      color: AfconHub.goldDeep,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      fontSize: 20,
                    ),
                  ),
                  Expanded(
                    child: _stepper(
                      team: widget.away,
                      value: _away,
                      onChanged: (v) => setState(() => _away = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AfconHub.gold,
                    foregroundColor: AfconHub.navy,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _sending ? null : _submit,
                  child: _sending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AfconHub.navy,
                          ),
                        )
                      : const Text(
                          'Valider mon pronostic',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Fermeture des pronostics au coup d\'envoi',
                style: TextStyle(color: AfconHub.textFaint, fontSize: 10.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧱 PETITS COMPOSANTS PARTAGÉS
// ═══════════════════════════════════════════════════════════════════════════

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: AfconHub.textDark,
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: AfconHub.outline,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class _AboutStat extends StatelessWidget {
  final String value;
  final String label;
  const _AboutStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AfconHub.background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: AfconHub.navy,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                color: AfconHub.textMuted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;
  const _ErrorBanner({required this.message, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AfconHub.tileRed,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off, color: AfconHub.liveRed, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AfconHub.alertText,
                fontSize: 11.5,
              ),
            ),
          ),
          TextButton(
            onPressed: onDismiss,
            child: const Text(
              'OK',
              style: TextStyle(
                color: AfconHub.liveRed,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _relativeTime(DateTime date) {
  final diff = DateTime.now().difference(date);
  if (diff.inMinutes < 1) return 'À l\'instant';
  if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'Il y a ${diff.inHours} h';
  return 'Il y a ${diff.inDays} j';
}
