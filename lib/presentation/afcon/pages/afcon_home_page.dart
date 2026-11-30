// lib/presentation/afcon/pages/afcon_home_page.dart
// HUB CAN 2027 THIX HUB PAMOJA - Design institutionnel 【entity-CAF¦canonical_name=CAF】 / AFCON 2027
// Header navy + SOS - Hero institutionnel - Pays hotes - Alerte
// Match du jour - Services Essentiels 12 tuiles - Formalites Regles Visa Douane
// Fan Zone - Traducteur - Footer institutionnel
// Icones Material uniquement, zero sticker emoji
// Zero Timer local : le notifier gere deja la loop live 15s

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

// Charte institutionnelle locale, compatible avec AfconHub existant
const _kNavy = Color(0xFF071530);
const _kNavy2 = Color(0xFF0A2342);
const _kGreen = Color(0xFF0A5C3F);
const _kGreenDark = Color(0xFF063E2B);
const _kGreenSoft = Color(0xFFE6F2EC);
const _kGold = Color(0xFFF2B705);
const _kGoldDeep = Color(0xFFB77900);
const _kGoldSoft = Color(0xFFFFF3C4);
const _kBg = Color(0xFFF2F4F7);
const _kLine = Color(0xFFE4E7EC);
const _kText = Color(0xFF101828);
const _kMuted = Color(0xFF667085);

// Types de guides formalites
enum _GuideType { rules, visa, customs }

// PAGE

class AfconHomePage extends ConsumerStatefulWidget {
  const AfconHomePage({
    super.key,
    this.onOpenSos,
    this.onOpenTranslator,
    this.onOpenDiscover,
  });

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
      notifier.stopLiveRefresh();
    } else if (state == AppLifecycleState.resumed) {
      notifier.resumeLiveRefresh();
      notifier.refreshMatches();
    }
  }

  // Navigation helpers

  void _push(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  void _openMatch(String id) => _push(MatchDetailPage(matchId: id));
  void _openSchedule({String? teamId}) =>
      _push(MatchSchedulePage(initialTeamId: teamId));
  void _openNews(AfconNews news) => _push(AfconNewsDetailPage(news: news));

  void _comingSoon(String name) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$name - bientot disponible')),
    );
  }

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
      _comingSoon('Centre Medical & Urgences');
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

  void _showGuide(_GuideType type) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _GuideSheet(type: type),
    );
  }

  // Match du jour : live > a venir aujourd hui > joue aujourd hui > prochain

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

  // BUILD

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
        backgroundColor: _kBg,
        body: RefreshIndicator(
          color: _kGoldDeep,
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
                      const SizedBox(height: 20),
                      _SectionHeader(
                        title: 'Match du Jour',
                        subtitle: 'Competition officielle CAF',
                        actionLabel: 'Calendrier',
                        onAction: _openSchedule,
                      ),
                      const SizedBox(height: 12),
                      _MatchOfDayCard(
                        state: state,
                        match: match,
                        livePulse: _livePulse,
                        onOpen: _openMatch,
                        onOpenSchedule: _openSchedule,
                      ),
                      const SizedBox(height: 20),
                      _ServicesGrid(
                        onMatchs: _openSchedule,
                        onNavette: () => _push(const StadiumMapPage()),
                        onMedical: _openMedical,
                        onAlertInfo: _showNewsSheet,
                        onRules: () => _showGuide(_GuideType.rules),
                        onVisa: () => _showGuide(_GuideType.visa),
                        onCustoms: () => _showGuide(_GuideType.customs),
                        onTickets: () =>
                            _comingSoon('Billetterie Officielle'),
                        comingSoon: _comingSoon,
                      ),
                      const SizedBox(height: 16),
                      _FormalitiesSection(
                        onRules: () => _showGuide(_GuideType.rules),
                        onVisa: () => _showGuide(_GuideType.visa),
                        onCustoms: () => _showGuide(_GuideType.customs),
                      ),
                      const SizedBox(height: 16),
                      _FanZoneBanner(
                        onPronostics: () => _showPredictionSheet(state),
                        comingSoon: _comingSoon,
                      ),
                      const SizedBox(height: 16),
                      _TranslatorBar(onTap: _openTranslator),
                      const SizedBox(height: 16),
                      const _InstitutionalFooter(),
                      const SizedBox(height: 110),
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

  // HEADER NAVY INSTITUTIONNEL

  SliverAppBar _buildAppBar(int unread) {
    return SliverAppBar(
      pinned: true,
      elevation: 0,
      toolbarHeight: 64,
      backgroundColor: _kNavy,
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
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Center(
              child: Text(
                'CAF',
                style: TextStyle(
                  color: _kGreen,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
          const SizedBox(width: 9),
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
                  color: _kGold,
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
            onTap: _openSos,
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

  // SHEET ALERT INFO / ACTUALITES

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
                      Icon(Icons.campaign, color: _kGoldDeep),
                      SizedBox(width: 8),
                      Text(
                        'Alert Info & Actualites',
                        style: TextStyle(
                          color: _kText,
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
                            'Aucune actualite publiee pour le moment',
                            style: TextStyle(color: _kMuted),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: news.length,
                          separatorBuilder: (_, __) =>
                              const Divider(color: _kLine),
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
                                    : _kGoldDeep,
                              ),
                              title: Text(
                                n.sanitizedTitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _kText,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${_relativeTime(n.publishedAt)} - '
                                '${n.readingTimeMinutes} min de lecture',
                                style: const TextStyle(
                                  color: Color(0xFF98A2B3),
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

  // SHEET EN SAVOIR PLUS

  void _showAboutSheet(AfconState state) {
    final teams =
        state.teamsById.isEmpty ? '24' : '${state.teamsById.length}';
    final stadiums = state.stadiumsById.isEmpty
        ? '9'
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
                    Text(
                      '${AfconTournament.edition} - ${AfconTournament.slogan}',
                      style: const TextStyle(
                        color: _kText,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      AfconTournament.tagline,
                      style: TextStyle(
                        color: _kGoldDeep,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _AboutStat(value: teams, label: 'Equipes'),
                        _AboutStat(value: '3', label: 'Pays hotes'),
                        _AboutStat(value: stadiums, label: 'Stades'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Kenya  -  Tanzanie  -  Ouganda\n'
                      '19 juin - 18 juillet 2027\n'
                      'Pamoja signifie Ensemble en swahili.',
                      style: TextStyle(
                        color: _kMuted,
                        fontSize: 13,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: _kGold,
                          foregroundColor: _kNavy,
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

  // SHEET PRONOSTIC REEL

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

// HERO + PAYS HOTES INSTITUTIONNEL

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
      height: 352,
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 308,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_kNavy, _kNavy2, _kGreenDark],
                ),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Opacity(
                      opacity: 0.28,
                      child: Image.asset(
                        'assets/images/afcon/hero_pamoja.jpg',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const SizedBox.shrink(),
                      ),
                    ),
                  ),
                  Positioned(
                    right: -40,
                    top: -30,
                    child: Container(
                      width: 170,
                      height: 170,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withOpacity(0.08),
                          width: 22,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: -10,
                    top: 0,
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _kGold.withOpacity(0.18),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 64),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.18),
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.verified,
                                    color: _kGold,
                                    size: 13,
                                  ),
                                  SizedBox(width: 5),
                                  Text(
                                    'OFFICIEL  -  CAF',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: _kGold,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'EDITION 36',
                                style: TextStyle(
                                  color: _kNavy,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _CafBadge(),
                            SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'AFCON 2027',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 32,
                                      fontWeight: FontWeight.w900,
                                      fontStyle: FontStyle.italic,
                                      height: 1.0,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  Text(
                                    'PAMOJA',
                                    style: TextStyle(
                                      color: _kGold,
                                      fontSize: 32,
                                      fontWeight: FontWeight.w900,
                                      fontStyle: FontStyle.italic,
                                      height: 1.0,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          AfconTournament.tagline,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          '19 juin - 18 juillet 2027  -  Kenya - Tanzanie - Ouganda',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: _kGold,
                                foregroundColor: _kNavy,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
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
                            const SizedBox(width: 10),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white70),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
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
          Positioned(
            left: 16,
            right: 16,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _kLine),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1A071530),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      for (final entry in _hostIso.entries)
                        _HostFlag(
                          country: entry.key,
                          iso: entry.value,
                          onTap: () {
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
                  const SizedBox(height: 10),
                  Container(height: 1, color: _kLine),
                  const SizedBox(height: 8),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _HeroMiniStat(value: '24', label: 'Equipes'),
                      _HeroMiniStat(value: '3', label: 'Pays hotes'),
                      _HeroMiniStat(value: '9', label: 'Stades'),
                      _HeroMiniStat(value: '52', label: 'Matchs'),
                    ],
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

class _HeroMiniStat extends StatelessWidget {
  final String value;
  final String label;
  const _HeroMiniStat({required this.value, required this.label});
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: _kNavy,
            fontSize: 15,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: _kMuted, fontSize: 10),
        ),
      ],
    );
  }
}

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
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.emoji_events, color: _kGreen, size: 28),
            SizedBox(height: 3),
            Text(
              'CAN',
              style: TextStyle(
                color: _kGreen,
                fontWeight: FontWeight.w900,
                fontSize: 15,
              ),
            ),
            Text(
              '27',
              style: TextStyle(
                color: _kGoldDeep,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
            Text(
              'KE - TZ - UG',
              style: TextStyle(
                color: _kMuted,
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
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: CachedNetworkImage(
                imageUrl: 'https://flagcdn.com/w160/$iso.png',
                width: 52,
                height: 34,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  width: 52,
                  height: 34,
                  color: _kBg,
                ),
                errorWidget: (_, __, ___) => SizedBox(
                  width: 52,
                  height: 34,
                  child: Center(
                    child: Text(
                      country.flagEmoji,
                      style: const TextStyle(fontSize: 22),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              country.label,
              style: const TextStyle(
                color: _kText,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              country == AfconCountry.tanzania
                  ? 'Dar es Salaam'
                  : country == AfconCountry.kenya
                      ? 'Nairobi'
                      : 'Kampala',
              style: const TextStyle(color: _kMuted, fontSize: 9),
            ),
          ],
        ),
      ),
    );
  }
}

// BANDEAU ALERT INFO INSTITUTIONNEL

class _AlertBanner extends StatelessWidget {
  final AfconNews? news;
  final VoidCallback onTap;
  const _AlertBanner({required this.news, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final message = news?.sanitizedTitle ??
        'Les billets AFCON 2027 sont disponibles des le 15 avril 2027.';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF7E0), Color(0xFFFFF3C4)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kGold.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _kNavy,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.campaign, color: _kGold, size: 22),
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
                        color: _kText,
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
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _kNavy,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'OFFICIEL',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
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
                    color: Color(0xFF344054),
                    fontSize: 11.5,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: _kNavy,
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

// MATCH DU JOUR INSTITUTIONNEL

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
            child: CircularProgressIndicator(color: _kGoldDeep),
          ),
        );
      }
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: AfconHub.cardDecoration(),
        child: Column(
          children: [
            const Icon(
              Icons.event_available,
              color: Color(0xFF98A2B3),
              size: 36,
            ),
            const SizedBox(height: 10),
            const Text(
              'Programme en cours de publication',
              style: TextStyle(
                color: _kText,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Le calendrier officiel sera publie par la CAF.',
              style: TextStyle(color: _kMuted, fontSize: 12),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onOpenSchedule,
              style: OutlinedButton.styleFrom(
                foregroundColor: _kNavy,
                side: const BorderSide(color: _kLine),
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
        : 'Stade a confirmer';
    return InkWell(
      onTap: () => onOpen(m.id),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _kLine),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A101828),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: const BoxDecoration(
                color: _kNavy,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.sports_soccer, color: _kGold, size: 16),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'CAN 2027  -  PHASE DE GROUPES',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  if (isLive)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AfconHub.liveRed,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'LIVE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                ],
              ),
            ),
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
                            color: _kText,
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
                            color: _kText,
                            fontWeight: FontWeight.w900,
                            fontSize: 22,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Termine',
                          style: TextStyle(
                            color: _kGreen,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ] else ...[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(
                              Icons.schedule,
                              color: Color(0xFF98A2B3),
                              size: 17,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'VS',
                              style: TextStyle(
                                color: _kGoldDeep,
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
                            color: _kMuted,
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
            const Divider(height: 1, color: _kLine),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 10, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_dayLabel(m.scheduledAt)} - $time '
                      '${AfconTournament.timeZone} - $venue',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _kMuted,
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: isLive ? AfconHub.liveRed : _kNavy,
                    borderRadius: BorderRadius.circular(22),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () => onOpen(m.id),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 9,
                        ),
                        child: Row(
                          children: [
                            Text(
                              isFinished
                                  ? 'Voir le match'
                                  : 'Suivre en direct',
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
          (team?.shortName ?? '-').toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _kText,
            fontWeight: FontWeight.w800,
            fontSize: 12.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          team?.name ?? 'A confirmer',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _kMuted, fontSize: 10),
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
      team?.country.flagEmoji ?? '',
      style: TextStyle(fontSize: size * 0.45),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: _kLine, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F101828),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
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

// SERVICES ESSENTIELS - 12 TUILES INSTITUTIONNELLES

class _ServicesGrid extends StatelessWidget {
  final VoidCallback onMatchs;
  final VoidCallback onNavette;
  final VoidCallback onMedical;
  final VoidCallback onAlertInfo;
  final VoidCallback onRules;
  final VoidCallback onVisa;
  final VoidCallback onCustoms;
  final VoidCallback onTickets;
  final void Function(String) comingSoon;
  const _ServicesGrid({
    required this.onMatchs,
    required this.onNavette,
    required this.onMedical,
    required this.onAlertInfo,
    required this.onRules,
    required this.onVisa,
    required this.onCustoms,
    required this.onTickets,
    required this.comingSoon,
  });
  @override
  Widget build(BuildContext context) {
    final services = <_Service>[
      _Service(
        Icons.sports_soccer,
        _kNavy,
        _kBg,
        'Matchs & Calendrier',
        'Resultats & programme',
        onMatchs,
      ),
      _Service(
        Icons.confirmation_number_outlined,
        _kGoldDeep,
        _kGoldSoft,
        'Billetterie',
        'Billets officiels',
        onTickets,
        badge: 'Officiel',
      ),
      _Service(
        Icons.apartment,
        _kGreen,
        _kGreenSoft,
        'Logement & Hotels',
        'Partenaires officiels',
        () => comingSoon('Logement & Hotels'),
      ),
      _Service(
        Icons.directions_bus_filled,
        Color(0xFFB54708),
        Color(0xFFFEF0C7),
        'Navette & Itineraire',
        'Stades & transports',
        onNavette,
      ),
      _Service(
        Icons.park_outlined,
        _kGreen,
        _kGreenSoft,
        'Guide Tourisme',
        'Safaris & Visites',
        () => comingSoon('Guide Tourisme'),
      ),
      _Service(
        Icons.medical_services_outlined,
        Color(0xFFB42318),
        Color(0xFFFEF3F2),
        'Centre Medical',
        'Urgences & soins',
        onMedical,
      ),
      _Service(
        Icons.restaurant_outlined,
        Color(0xFF93370D),
        Color(0xFFFFFAEB),
        'Restaurants',
        'Gastronomie locale',
        () => comingSoon('Restaurants & Gastronomie'),
      ),
      _Service(
        Icons.shopping_bag_outlined,
        Color(0xFF6941C6),
        Color(0xFFF4F3FF),
        'AFCON Shop',
        'Produits officiels',
        () => comingSoon('AFCON Shop'),
      ),
      _Service(
        Icons.gavel_outlined,
        _kNavy,
        _kBg,
        'Regles du Tournoi',
        'Regles & stade',
        onRules,
        badge: 'Nouveau',
      ),
      _Service(
        Icons.travel_explore_outlined,
        _kGreen,
        _kGreenSoft,
        'Visa & Entree',
        'Conditions d entree',
        onVisa,
        badge: 'Nouveau',
      ),
      _Service(
        Icons.luggage_outlined,
        _kGoldDeep,
        _kGoldSoft,
        'Douane & Bagages',
        'Limites & interdits',
        onCustoms,
        badge: 'Nouveau',
      ),
      _Service(
        Icons.info_outline,
        _kNavy,
        Color(0xFFEFF8FF),
        'Alert Info',
        'Informations officielles',
        onAlertInfo,
      ),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.grid_view_rounded, color: _kGoldDeep, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Services Essentiels',
                  style: TextStyle(
                    color: _kText,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '12 SERVICES',
                style: TextStyle(
                  color: _kMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          const Padding(
            padding: EdgeInsets.only(left: 28),
            child: Text(
              'Tout en un, pense pour vous',
              style: TextStyle(color: _kMuted, fontSize: 12.5),
            ),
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
  final String? badge;
  const _Service(
    this.icon,
    this.iconColor,
    this.bg,
    this.title,
    this.subtitle,
    this.onTap, {
    this.badge,
  });
}

class _ServiceTile extends StatelessWidget {
  final _Service service;
  const _ServiceTile({required this.service});
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: service.onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kLine),
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: service.bg,
                        shape: BoxShape.circle,
                        border: Border.all(color: _kLine),
                      ),
                      child: Icon(
                        service.icon,
                        color: service.iconColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      service.title,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _kText,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      service.subtitle,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _kMuted,
                        fontSize: 9,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
              if (service.badge != null)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: _kNavy,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      service.badge!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 7.5,
                        fontWeight: FontWeight.w800,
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
}

// VOYAGE & FORMALITES - REGLES VISA DOUANE

class _FormalitiesSection extends StatelessWidget {
  final VoidCallback onRules;
  final VoidCallback onVisa;
  final VoidCallback onCustoms;
  const _FormalitiesSection({
    required this.onRules,
    required this.onVisa,
    required this.onCustoms,
  });
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.assignment_ind_outlined, color: _kGreen, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Voyage & Formalites',
                  style: TextStyle(
                    color: _kText,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _PillInstitutionnel(label: 'GUIDE OFFICIEL'),
            ],
          ),
          const SizedBox(height: 4),
          const Padding(
            padding: EdgeInsets.only(left: 28),
            child: Text(
              'Preparez votre voyage en toute serenite',
              style: TextStyle(color: _kMuted, fontSize: 12.5),
            ),
          ),
          const SizedBox(height: 14),
          _FormalitiesCard(
            icon: Icons.gavel_outlined,
            iconBg: _kBg,
            iconColor: _kNavy,
            title: 'Regles du Tournoi & du Stade',
            desc:
                'Duree des matchs, VAR, fair-play, objets interdits et acces au stade.',
            chips: ['VAR', 'Fair-play', 'Objets interdits'],
            cta: 'Lire les regles',
            onTap: onRules,
          ),
          const SizedBox(height: 10),
          _FormalitiesCard(
            icon: Icons.travel_explore_outlined,
            iconBg: _kGreenSoft,
            iconColor: _kGreen,
            title: 'Visa & Entree',
            desc:
                'eVisa Kenya, Tanzanie, Ouganda. Documents a preparer selon votre passeport.',
            chips: ['eVisa KE', 'eVisa TZ', 'eVisa UG'],
            cta: 'Verifier mon visa',
            onTap: onVisa,
          ),
          const SizedBox(height: 10),
          _FormalitiesCard(
            icon: Icons.luggage_outlined,
            iconBg: _kGoldSoft,
            iconColor: _kGoldDeep,
            title: 'Douane & Bagages',
            desc:
                'Devises a declarer, bagages autorises, medicaments et produits interdits.',
            chips: ['Devises', 'Medicaments', 'Materiel'],
            cta: 'Voir les limites',
            onTap: onCustoms,
          ),
        ],
      ),
    );
  }
}

class _FormalitiesCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String desc;
  final List<String> chips;
  final String cta;
  final VoidCallback onTap;
  const _FormalitiesCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.desc,
    required this.chips,
    required this.cta,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kLine),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: _kText,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      desc,
                      style: const TextStyle(
                        color: _kMuted,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final c in chips)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _kBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              c,
                              style: const TextStyle(
                                color: _kText,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          cta,
                          style: const TextStyle(
                            color: _kNavy,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.arrow_forward,
                          color: _kNavy,
                          size: 14,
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
    );
  }
}

class _PillInstitutionnel extends StatelessWidget {
  final String label;
  const _PillInstitutionnel({required this.label});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _kGold,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: _kNavy,
          fontSize: 9,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

// FAN ZONE INSTITUTIONNELLE VERT CAF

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
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_kGreen, _kGreenDark, _kNavy],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _kGold.withOpacity(0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.groups_outlined,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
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
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _kGold,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Communaute - Fun',
                      style: TextStyle(
                        color: _kNavy,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Spacer(),
                  const Icon(Icons.chevron_right, color: Colors.white),
                ],
              ),
              const SizedBox(height: 10),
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
                  color: Colors.white.withOpacity(0.78),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _FanChip(
                    icon: Icons.emoji_events_outlined,
                    label: 'Pronostics',
                    onTap: onPronostics,
                  ),
                  _FanChip(
                    icon: Icons.photo_camera_outlined,
                    label: 'Photos des fans',
                    onTap: () => comingSoon('Photos des fans'),
                  ),
                  _FanChip(
                    icon: Icons.chat_bubble_outline,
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

// BARRE TRADUCTEUR INSTITUTIONNELLE

class _TranslatorBar extends StatelessWidget {
  final VoidCallback onTap;
  const _TranslatorBar({required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kLine),
          ),
          child: Row(
            children: [
              const _MicButton(color: _kNavy, icon: Icons.mic_none_outlined),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.translate, color: _kNavy, size: 16),
                        SizedBox(width: 6),
                        Text(
                          'Traducteur',
                          style: TextStyle(
                            color: _kText,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Traduction en direct - 45 langues - Parlez ou tapez',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _kMuted, fontSize: 10.5),
                    ),
                    SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _LangChip(label: 'FR'),
                        SizedBox(width: 4),
                        _LangChip(label: 'EN'),
                        SizedBox(width: 4),
                        _LangChip(label: 'SW'),
                        SizedBox(width: 4),
                        _LangChip(label: 'AR'),
                        SizedBox(width: 4),
                        _LangChip(label: 'PT'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const _MicButton(color: _kGold, icon: Icons.mic),
            ],
          ),
        ),
      ),
    );
  }
}

class _LangChip extends StatelessWidget {
  final String label;
  const _LangChip({required this.label});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: _kBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _kLine),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: _kText,
          fontSize: 9,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _MicButton extends StatelessWidget {
  final Color color;
  final IconData icon;
  const _MicButton({required this.color, required this.icon});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Icon(icon, color: color == _kGold ? _kNavy : Colors.white, size: 20),
    );
  }
}

// SHEET PRONOSTIC REEL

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
        const SnackBar(content: Text('Pronostic enregistre. Bonne chance !')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      messenger.showSnackBar(SnackBar(content: Text('Erreur : $e')));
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
          team?.shortName ?? '-',
          style: const TextStyle(
            color: _kText,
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
              color: _kGoldDeep,
            ),
            Text(
              '$value',
              style: const TextStyle(
                color: _kText,
                fontSize: 26,
                fontWeight: FontWeight.w900,
              ),
            ),
            IconButton(
              onPressed: value < 20 ? () => onChanged(value + 1) : null,
              icon: const Icon(Icons.add_circle_outline),
              color: _kGoldDeep,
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
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.emoji_events_outlined, color: _kGoldDeep, size: 20),
                  SizedBox(width: 6),
                  Text(
                    'Mon pronostic',
                    style: TextStyle(
                      color: _kText,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                DateFormat('EEE d MMM - HH:mm', 'fr_FR')
                    .format(widget.match.scheduledAt),
                style: const TextStyle(color: _kMuted, fontSize: 12),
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
                      color: _kGoldDeep,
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
                    backgroundColor: _kGold,
                    foregroundColor: _kNavy,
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
                            color: _kNavy,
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
                style: TextStyle(color: Color(0xFF98A2B3), fontSize: 10.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// SHEET GUIDE REGLES / VISA / DOUANE

class _GuideSheet extends StatelessWidget {
  final _GuideType type;
  const _GuideSheet({required this.type});

  String get _title {
    switch (type) {
      case _GuideType.rules:
        return 'Regles du Tournoi & du Stade';
      case _GuideType.visa:
        return 'Visa & Entree';
      case _GuideType.customs:
        return 'Douane & Bagages';
    }
  }

  String get _subtitle {
    switch (type) {
      case _GuideType.rules:
        return 'A respecter pour profiter du tournoi';
      case _GuideType.visa:
        return 'Verifiez vos documents avant le depart';
      case _GuideType.customs:
        return 'Ce que vous pouvez apporter';
    }
  }

  IconData get _icon {
    switch (type) {
      case _GuideType.rules:
        return Icons.gavel_outlined;
      case _GuideType.visa:
        return Icons.travel_explore_outlined;
      case _GuideType.customs:
        return Icons.luggage_outlined;
    }
  }

  List<Map<String, List<String>>> get _sections {
    switch (type) {
      case _GuideType.rules:
        return [
          {
            'Match': [
              'Match de 90 minutes, prolongations et tirs au but en phase finale',
              'VAR en place sur tous les matchs',
              'Remplacements selon le reglement CAF en vigueur',
            ]
          },
          {
            'Fair-play & securite': [
              'Respect des supporters, des joueurs et des officiels',
              'Pas de fumigenes, pas de lasers, pas de drones',
              'Pas de banderoles haineuses ou politiques',
            ]
          },
          {
            'Acces au stade': [
              'Arrivee recommandee 2h avant le coup d envoi',
              'Billet + piece d identite obligatoires',
              'Sac transparent recommande, controle de securite a l entree',
              'Bouteilles en verre, armes et objets tranchants interdits',
            ]
          },
        ];
      case _GuideType.visa:
        return [
          {
            'Documents de base': [
              'Passeport valide 6 mois apres la date de retour',
              'Billet retour ou de continuation',
              'Preuve d hebergement et billet de match',
              'Assurance voyage recommandee',
            ]
          },
          {
            'Kenya': [
              'eVisa / ETA a demander en ligne au moins 3 jours avant',
              'Photo passeport et justificatif d hebergement requis',
            ]
          },
          {
            'Tanzanie': [
              'eVisa en ligne ou visa selon votre nationalite',
              'Verifiez les conditions specifiques a votre passeport',
            ]
          },
          {
            'Ouganda': [
              'eVisa en ligne',
              'Visa touristique Afrique de l Est possible pour voyages multiples Kenya - Ouganda - Rwanda',
            ]
          },
        ];
      case _GuideType.customs:
        return [
          {
            'Devises': [
              'Declarez les montants superieurs a 10 000 USD en equivalent',
              'Conservez les recus de change',
            ]
          },
          {
            'Bagages autorises': [
              'Vetements, effets personnels et appareil photo amateur',
              'Medicaments avec ordonnance et en quantite raisonnable',
            ]
          },
          {
            'Interdits': [
              'Drogues, armes, contrefacons',
              'Produits animaux ou vegetaux non declares',
              'Produits dangereux ou inflammables',
            ]
          },
          {
            'Conseil': [
              'Conservez vos factures pour un eventuel remboursement de taxe',
              'Declarez le materiel professionnel a l arrivee',
            ]
          },
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const _SheetHandle(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _kNavy,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_icon, color: _kGold, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _title,
                        style: const TextStyle(
                          color: _kText,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        _subtitle,
                        style: const TextStyle(
                          color: _kMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _kLine),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              children: [
                for (final section in _sections) ...[
                  Text(
                    section.keys.first,
                    style: const TextStyle(
                      color: _kNavy,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final item in section.values.first)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            margin: const EdgeInsets.only(top: 6),
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: _kGold,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item,
                              style: const TextStyle(
                                color: Color(0xFF344054),
                                fontSize: 13,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 10),
                ],
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _kBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: _kNavy, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Informations indicatives. Verifiez toujours les regles officielles CAF et les sites consulaires avant votre depart.',
                          style: TextStyle(
                            color: _kMuted,
                            fontSize: 11,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// PETITS COMPOSANTS PARTAGES

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;
  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _kText,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(color: _kMuted, fontSize: 12),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: onAction,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                actionLabel,
                style: const TextStyle(
                  color: _kNavy,
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
              const Icon(Icons.chevron_right, color: _kNavy, size: 16),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);
  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: _kText,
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
        color: _kLine,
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
          color: _kBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: _kNavy,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(label, style: const TextStyle(color: _kMuted, fontSize: 11)),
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
        color: const Color(0xFFFEF3F2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off, color: AfconHub.liveRed, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Color(0xFF7A271A), fontSize: 11.5),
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

class _InstitutionalFooter extends StatelessWidget {
  const _InstitutionalFooter();
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kNavy,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Center(
                  child: Text(
                    'CAF',
                    style: TextStyle(
                      color: _kGreen,
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'THIX HUB  -  PAMOJA',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.4,
                      ),
                    ),
                    Text(
                      'Plateforme des supporters - AFCON 2027',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _kGold,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  '2027',
                  style: TextStyle(
                    color: _kNavy,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(height: 1, color: Colors.white.withOpacity(0.12)),
          const SizedBox(height: 12),
          const Text(
            'Kenya - Tanzanie - Ouganda  |  19 juin - 18 juillet 2027\nContenu officiel 【entity-CAF¦canonical_name=CAF】, donnees en direct et services pour les supporters.',
            style: TextStyle(color: Colors.white60, fontSize: 11, height: 1.5),
          ),
          const SizedBox(height: 8),
          const Text(
            'THIX HUB  x  SONATHIX GROUP',
            style: TextStyle(
              color: _kGold,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

String _relativeTime(DateTime date) {
  final diff = DateTime.now().difference(date);
  if (diff.inMinutes < 1) return 'A l\'instant';
  if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'Il y a ${diff.inHours} h';
  return 'Il y a ${diff.inDays} j';
}
