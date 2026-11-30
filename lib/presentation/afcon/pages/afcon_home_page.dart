// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/afcon_home_page.dart
// 🏠 HUB CAN 2027 « THIX HUB — PAMOJA » — Premium Institutionnel GLASS
// ─ Verre dépoli (BackdropFilter) · Or / Rouge / Navy · Typo compacte
// ─ Chaque élément dans un panneau glass · Zéro chevauchement
// ─ Tuiles sans blur (perf) · Zéro Timer local (loop live du notifier)
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:ui';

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

// ─── Palette institutionnelle glass ───
const _kNavy = Color(0xFF0A1F44);
const _kNavyDeep = Color(0xFF060D1F);
const _kNavyPanel = Color(0xF20A1428);
const _kGold = Color(0xFFF2B705);
const _kGoldSoft = Color(0xFFFFD75E);
const _kSos = Color(0xFFFF2D4D);
const _kLive = Color(0xFFE5484D);
const _kGreen = Color(0xFF0A5C3F);
const _kGlass = Color(0x12FFFFFF); // verre 7%
const _kGlassBorder = Color(0x24FFFFFF); // bordure 14%
const _kText = Color(0xFFF5F7FA);
const _kMuted = Color(0x99FFFFFF); // 60%
const _kFaint = Color(0x61FFFFFF); // 38%

enum _GuideType { rules, visa, customs }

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

  // ─── Navigation ───

  void _push(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  void _openMatch(String id) => _push(MatchDetailPage(matchId: id));
  void _openSchedule({String? teamId}) =>
      _push(MatchSchedulePage(initialTeamId: teamId));
  void _openNews(AfconNews news) => _push(AfconNewsDetailPage(news: news));

  void _comingSoon(String name) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$name — bientôt disponible')),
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

  void _showGuide(_GuideType type) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _GuideSheet(type: type),
    );
  }

  // ─── Match du jour : live > à venir auj. > joué auj. > prochain ───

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
        systemNavigationBarColor: _kNavyDeep,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _kNavyDeep,
        body: Stack(
          children: [
            const Positioned.fill(child: _PageBackground()),
            RefreshIndicator(
              color: _kGold,
              backgroundColor: _kNavy,
              onRefresh: () =>
                  ref.read(afconNotifierProvider.notifier).refreshMatches(),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  _buildAppBar(unread),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _HeroSection(state: state),
                          const SizedBox(height: 12),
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
                          const SizedBox(height: 16),
                          _SectionHeader(
                            title: 'Match du Jour',
                            subtitle: 'Compétition officielle CAF',
                            actionLabel: 'Calendrier',
                            onAction: _openSchedule,
                          ),
                          const SizedBox(height: 8),
                          _MatchOfDayCard(
                            state: state,
                            match: match,
                            livePulse: _livePulse,
                            onOpen: _openMatch,
                            onOpenSchedule: _openSchedule,
                          ),
                          const SizedBox(height: 16),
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
                          const SizedBox(height: 12),
                          _FormalitiesSection(
                            onRules: () => _showGuide(_GuideType.rules),
                            onVisa: () => _showGuide(_GuideType.visa),
                            onCustoms: () => _showGuide(_GuideType.customs),
                          ),
                          const SizedBox(height: 12),
                          _FanZoneBanner(
                            onPronostics: () => _showPredictionSheet(state),
                            comingSoon: _comingSoon,
                          ),
                          const SizedBox(height: 12),
                          _TranslatorBar(onTap: _openTranslator),
                          const SizedBox(height: 12),
                          const _InstitutionalFooter(),
                          const SizedBox(height: 110),
                        ],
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

  // ═════════════════════════════════════════════════════════════════════
  // 🎨 HEADER NAVY GLASS
  // ═════════════════════════════════════════════════════════════════════

  SliverAppBar _buildAppBar(int unread) {
    return SliverAppBar(
      pinned: true,
      elevation: 0,
      toolbarHeight: 56,
      backgroundColor: const Color(0xE6081226),
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      titleSpacing: 0,
      leading: IconButton(
        icon: const Icon(Icons.menu, color: _kText, size: 21),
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
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: _kGlass,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _kGlassBorder),
            ),
            child: const Center(
              child: Text(
                'CAF',
                style: TextStyle(
                  color: _kGold,
                  fontWeight: FontWeight.w900,
                  fontSize: 9.5,
                  letterSpacing: 0.5,
                ),
              ),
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
                  color: _kText,
                  fontWeight: FontWeight.w900,
                  fontSize: 13.5,
                  letterSpacing: 0.5,
                ),
              ),
              Text(
                'PAMOJA | KE - TZ - UG',
                style: TextStyle(
                  color: _kGold,
                  fontWeight: FontWeight.w700,
                  fontSize: 7.5,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          constraints: const BoxConstraints.tightFor(width: 32, height: 32),
          padding: EdgeInsets.zero,
          icon: const Icon(Icons.search, color: _kText, size: 20),
          onPressed: _showSearch,
        ),
        Badge(
          isLabelVisible: unread > 0,
          label: Text('${unread > 99 ? '99+' : unread}'),
          backgroundColor: _kSos,
          child: IconButton(
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            padding: EdgeInsets.zero,
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: _kText,
              size: 20,
            ),
            onPressed: _showNewsSheet,
          ),
        ),
        const SizedBox(width: 6),
        Material(
          color: _kSos,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: _openSos,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: Colors.white, size: 13),
                  SizedBox(width: 3),
                  Text(
                    'SOS',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // 📰 SHEET NEWS (glass sombre)
  // ═════════════════════════════════════════════════════════════════════

  void _showNewsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _SheetShell(
        heightFactor: 0.7,
        child: Consumer(
          builder: (context, ref, _) {
            final news = ref.watch(afconVisibleNewsProvider);
            return Column(
              children: [
                const _SheetHandle(),
                const Padding(
                  padding: EdgeInsets.fromLTRB(18, 4, 18, 10),
                  child: Row(
                    children: [
                      Icon(Icons.campaign, color: _kGold, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Alert Info & Actualités',
                        style: TextStyle(
                          color: _kText,
                          fontSize: 14,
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
                            style: TextStyle(color: _kMuted, fontSize: 12),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: news.length,
                          separatorBuilder: (_, __) =>
                              const Divider(color: _kGlassBorder, height: 1),
                          itemBuilder: (_, i) {
                            final n = news[i];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                n.isBreakingNews
                                    ? Icons.flash_on
                                    : Icons.article_outlined,
                                color: n.isBreakingNews ? _kLive : _kGold,
                                size: 20,
                              ),
                              title: Text(
                                n.sanitizedTitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _kText,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${_relativeTime(n.publishedAt)} · '
                                '${n.readingTimeMinutes} min de lecture',
                                style: const TextStyle(
                                  color: _kFaint,
                                  fontSize: 10,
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
    final stadiums =
        state.stadiumsById.isEmpty ? '9' : '${state.stadiumsById.length}';
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _SheetShell(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SheetHandle(),
                const Text(
                  '${AfconTournament.edition} — ${AfconTournament.slogan}',
                  style: TextStyle(
                    color: _kText,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  AfconTournament.tagline,
                  style: TextStyle(
                    color: _kGold,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _AboutStat(value: teams, label: 'Équipes'),
                    _AboutStat(value: '3', label: 'Pays hôtes'),
                    _AboutStat(value: stadiums, label: 'Stades'),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Kenya · Tanzanie · Ouganda\n'
                  '19 juin – 18 juillet 2027\n'
                  '« Pamoja » signifie « Ensemble » en swahili.',
                  style: TextStyle(color: _kMuted, fontSize: 11, height: 1.6),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _kGold,
                      foregroundColor: _kNavyDeep,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      _openSchedule();
                    },
                    icon: const Icon(Icons.calendar_month, size: 16),
                    label: const Text(
                      'Voir le calendrier complet',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🎯 SHEET PRONOSTIC (réel)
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
// 🌌 FOND NAVY + HALOS (or / rouge / vert)
// ═══════════════════════════════════════════════════════════════════════════

class _PageBackground extends StatelessWidget {
  const _PageBackground();

  Widget _glow(double size, Color c) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [c, c.withOpacity(0)]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF081226), _kNavy, _kNavyDeep],
                  stops: [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
          Positioned(top: -70, right: -60, child: _glow(240, _kGold.withOpacity(0.14))),
          Positioned(top: 300, left: -90, child: _glow(220, _kSos.withOpacity(0.09))),
          Positioned(bottom: -50, right: -40, child: _glow(200, _kGreen.withOpacity(0.14))),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧊 VERRE DÉPOLI — panneau réutilisable (blur désactivable pour perf)
// ═══════════════════════════════════════════════════════════════════════════

class _Glass extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blur;
  final Color tint;
  final Color border;
  final Gradient? gradient;

  const _Glass({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = 18,
    this.blur = 18,
    this.tint = _kGlass,
    this.border = _kGlassBorder,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    final panel = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? tint : null,
        gradient: gradient,
        borderRadius: r,
        border: Border.all(color: border),
      ),
      child: child,
    );
    if (blur <= 0) return panel; // tuiles : glass sans blur (léger)
    return ClipRRect(
      borderRadius: r,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: panel,
      ),
    );
  }
}

/// Coque glass sombre des bottom sheets.
class _SheetShell extends StatelessWidget {
  final Widget child;
  final double? heightFactor;
  const _SheetShell({required this.child, this.heightFactor});

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          height: heightFactor != null ? h * heightFactor! : null,
          decoration: const BoxDecoration(
            color: _kNavyPanel,
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            border: Border(top: BorderSide(color: _kGlassBorder)),
          ),
          child: child,
        ),
      ),
    );
  }
}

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
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(color: _kFaint, fontSize: 9.5),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                actionLabel,
                style: const TextStyle(
                  color: _kGold,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
              ),
              const Icon(Icons.chevron_right, color: _kGold, size: 14),
            ],
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🖼️ HERO GLASS — un seul panneau, zéro chevauchement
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
    return _Glass(
      blur: 22,
      radius: 20,
      padding: const EdgeInsets.all(14),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          _kGold.withOpacity(0.10),
          Colors.white.withOpacity(0.05),
          _kGreen.withOpacity(0.10),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Badges institutionnels
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _kGlass,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _kGold.withOpacity(0.45)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.verified, color: _kGold, size: 11),
                    SizedBox(width: 4),
                    Text(
                      'OFFICIEL · CAF',
                      style: TextStyle(
                        color: _kText,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _kGold,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  'ÉDITION 36',
                  style: TextStyle(
                    color: _kNavyDeep,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Titre compact + badge CAN
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const _CafBadge(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'AFCON 2027',
                      style: TextStyle(
                        color: _kText,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        height: 1.05,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      'PAMOJA',
                      style: TextStyle(
                        color: _kGold,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        height: 1.05,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            AfconTournament.tagline,
            style: TextStyle(
              color: _kText,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            '19 juin – 18 juillet 2027 · Kenya · Tanzanie · Ouganda',
            style: TextStyle(color: _kMuted, fontSize: 10),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _kGold,
                  foregroundColor: _kNavyDeep,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
                onPressed: () => _about(context, ref),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('En savoir plus'),
                    SizedBox(width: 2),
                    Icon(Icons.chevron_right, size: 14),
                  ],
                ),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: _kText,
                  side: const BorderSide(color: _kGlassBorder),
                  backgroundColor: _kGlass,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
                onPressed: () => _about(context, ref),
                child: const Text('Pamoja · Ensemble'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(height: 1, color: _kGlassBorder),
          const SizedBox(height: 10),
          // Pays hôtes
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
                        builder: (_) =>
                            MatchSchedulePage(initialTeamId: hostTeam?.id),
                      ),
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 10),
          Container(height: 1, color: _kGlassBorder),
          const SizedBox(height: 8),
          // Mini stats
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _HeroMiniStat(value: '24', label: 'Équipes'),
              _HeroMiniStat(value: '3', label: 'Pays hôtes'),
              _HeroMiniStat(value: '9', label: 'Stades'),
              _HeroMiniStat(value: '52', label: 'Matchs'),
            ],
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
            color: _kGold,
            fontSize: 13,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: _kFaint, fontSize: 8.5),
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
      height: 72,
      errorBuilder: (_, __, ___) => Container(
        width: 58,
        height: 72,
        decoration: BoxDecoration(
          color: _kGlass,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _kGold.withOpacity(0.4)),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.emoji_events, color: _kGold, size: 20),
            SizedBox(height: 2),
            Text(
              'CAN',
              style: TextStyle(
                color: _kText,
                fontWeight: FontWeight.w900,
                fontSize: 11,
              ),
            ),
            Text(
              '27',
              style: TextStyle(
                color: _kGold,
                fontWeight: FontWeight.w900,
                fontSize: 10,
              ),
            ),
            Text(
              'KE·TZ·UG',
              style: TextStyle(
                color: _kFaint,
                fontSize: 6,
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
              borderRadius: BorderRadius.circular(5),
              child: CachedNetworkImage(
                imageUrl: 'https://flagcdn.com/w160/$iso.png',
                width: 44,
                height: 29,
                fit: BoxFit.cover,
                placeholder: (_, __) =>
                    Container(width: 44, height: 29, color: _kGlass),
                errorWidget: (_, __, ___) => SizedBox(
                  width: 44,
                  height: 29,
                  child: Center(
                    child: Text(
                      country.flagEmoji,
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              country.label,
              style: const TextStyle(
                color: _kText,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              country == AfconCountry.tanzania
                  ? 'Dar es Salaam'
                  : country == AfconCountry.kenya
                      ? 'Nairobi'
                      : 'Kampala',
              style: const TextStyle(color: _kFaint, fontSize: 8),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📢 ALERTE GLASS OR
// ═══════════════════════════════════════════════════════════════════════════

class _AlertBanner extends StatelessWidget {
  final AfconNews? news;
  final VoidCallback onTap;
  const _AlertBanner({required this.news, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final message = news?.sanitizedTitle ??
        'Les billets AFCON 2027 sont disponibles dès le 15 avril 2027.';
    return _Glass(
      blur: 16,
      radius: 16,
      padding: const EdgeInsets.all(12),
      tint: _kGold.withOpacity(0.10),
      border: _kGold.withOpacity(0.40),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _kGold,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.campaign, color: _kNavyDeep, size: 18),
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
                        fontSize: 11.5,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: _kLive,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: _kGlass,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: _kGlassBorder),
                      ),
                      child: const Text(
                        'OFFICIEL',
                        style: TextStyle(
                          color: _kGold,
                          fontSize: 7,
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
                    color: _kMuted,
                    fontSize: 10,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: _kGold,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                child: Row(
                  children: [
                    Text(
                      'Voir plus',
                      style: TextStyle(
                        color: _kNavyDeep,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Icon(Icons.chevron_right, color: _kNavyDeep, size: 13),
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
// ⚽ MATCH DU JOUR GLASS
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
      return _Glass(
        child: Column(
          children: [
            const Icon(Icons.event_available, color: _kFaint, size: 28),
            const SizedBox(height: 8),
            const Text(
              'Programme en cours de publication',
              style: TextStyle(
                color: _kText,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 3),
            const Text(
              'Le calendrier officiel sera publié par la CAF.',
              style: TextStyle(color: _kFaint, fontSize: 10),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: onOpenSchedule,
              style: OutlinedButton.styleFrom(
                foregroundColor: _kGold,
                side: const BorderSide(color: _kGlassBorder),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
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
      borderRadius: BorderRadius.circular(18),
      child: _Glass(
        radius: 18,
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            // Bandeau compétition
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                border: const Border(bottom: BorderSide(color: _kGlassBorder)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.sports_soccer, color: _kGold, size: 13),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'CAN 2027 · ${m.stage.label.toUpperCase()}',
                      style: const TextStyle(
                        color: _kMuted,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  if (isLive)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: _kLive,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'LIVE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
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
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: _kLive.withOpacity(
                                    0.4 + livePulse.value * 0.6,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Text(
                              'LIVE',
                              style: TextStyle(
                                color: _kLive,
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          m.displayScore,
                          style: const TextStyle(
                            color: _kText,
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                          ),
                        ),
                        Text(
                          "${m.currentMinute ?? 0}'",
                          style: const TextStyle(
                            color: _kLive,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ] else if (isFinished) ...[
                        Text(
                          m.displayScore,
                          style: const TextStyle(
                            color: _kText,
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Terminé',
                          style: TextStyle(
                            color: _kGoldSoft,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ] else ...[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.schedule, color: _kFaint, size: 14),
                            SizedBox(width: 5),
                            Text(
                              'VS',
                              style: TextStyle(
                                color: _kGold,
                                fontWeight: FontWeight.w900,
                                fontStyle: FontStyle.italic,
                                fontSize: 19,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          time,
                          style: const TextStyle(
                            color: _kMuted,
                            fontSize: 11,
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
            const Divider(height: 1, color: _kGlassBorder),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 9, 9, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_dayLabel(m.scheduledAt)} · $time '
                      '${AfconTournament.timeZone} · $venue',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _kFaint,
                        fontSize: 9.5,
                        height: 1.35,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: isLive ? _kLive : _kGold,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => onOpen(m.id),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                        child: Row(
                          children: [
                            Text(
                              isFinished ? 'Voir le match' : 'Suivre en direct',
                              style: TextStyle(
                                color: isLive ? Colors.white : _kNavyDeep,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.play_circle_fill,
                              color: isLive ? Colors.white : _kNavyDeep,
                              size: 14,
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
        _TeamFlagCircle(team: team, size: 48),
        const SizedBox(height: 6),
        Text(
          (team?.shortName ?? '—').toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _kText,
            fontWeight: FontWeight.w800,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          team?.name ?? 'À confirmer',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _kFaint, fontSize: 8.5),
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
      style: TextStyle(fontSize: size * 0.42),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _kGlass,
        border: Border.all(color: _kGlassBorder, width: 1.5),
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
// 🧩 SERVICES ESSENTIELS — 12 tuiles glass compactes (sans blur = perf)
// ═══════════════════════════════════════════════════════════════════════════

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
      _Service(Icons.sports_soccer, _kGold, 'Matchs & Calendrier',
          'Résultats & programme', onMatchs),
      _Service(Icons.confirmation_number_outlined, _kGold, 'Billetterie',
          'Billets officiels', onTickets, badge: 'Officiel'),
      _Service(Icons.apartment, _kGoldSoft, 'Logement & Hôtels',
          'Partenaires officiels', () => comingSoon('Logement & Hôtels')),
      _Service(Icons.directions_bus_filled, _kGoldSoft, 'Navette & Itinéraire',
          'Stades & transports', onNavette),
      _Service(Icons.park_outlined, _kGoldSoft, 'Guide Tourisme',
          'Safaris & Visites', () => comingSoon('Guide Tourisme')),
      _Service(Icons.medical_services_outlined, _kLive, 'Centre Médical',
          'Urgences & soins', onMedical),
      _Service(Icons.restaurant_outlined, _kGoldSoft, 'Restaurants',
          'Gastronomie locale', () => comingSoon('Restaurants & Gastronomie')),
      _Service(Icons.shopping_bag_outlined, _kGoldSoft, 'AFCON Shop',
          'Produits officiels', () => comingSoon('AFCON Shop')),
      _Service(Icons.gavel_outlined, _kGold, 'Règles du Tournoi',
          'Règles & stade', onRules, badge: 'Nouveau'),
      _Service(Icons.travel_explore_outlined, _kGold, 'Visa & Entrée',
          'Conditions d\'entrée', onVisa, badge: 'Nouveau'),
      _Service(Icons.luggage_outlined, _kGold, 'Douane & Bagages',
          'Limites & interdits', onCustoms, badge: 'Nouveau'),
      _Service(Icons.info_outline, _kGold, 'Alert Info',
          'Informations officielles', onAlertInfo),
    ];

    return _Glass(
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.grid_view_rounded, color: _kGold, size: 16),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'Services Essentiels',
                  style: TextStyle(
                    color: _kText,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: _kGlass,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _kGlassBorder),
                ),
                child: const Text(
                  '12 SERVICES',
                  style: TextStyle(
                    color: _kFaint,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          const Padding(
            padding: EdgeInsets.only(left: 23),
            child: Text(
              'Tout en un, pensé pour vous',
              style: TextStyle(color: _kFaint, fontSize: 9.5),
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.85,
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
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? badge;
  const _Service(
    this.icon,
    this.iconColor,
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
      color: Colors.transparent,
      child: InkWell(
        onTap: service.onTap,
        borderRadius: BorderRadius.circular(12),
        child: _Glass(
          blur: 0, // ⚡ glass sans blur : 12 tuiles légères
          radius: 12,
          padding: const EdgeInsets.all(7),
          tint: Colors.white.withOpacity(0.05),
          border: Colors.white.withOpacity(0.10),
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: service.iconColor.withOpacity(0.14),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: service.iconColor.withOpacity(0.35),
                        ),
                      ),
                      child: Icon(service.icon, color: service.iconColor, size: 17),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      service.title,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _kText,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      service.subtitle,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _kFaint, fontSize: 8, height: 1.15),
                    ),
                  ],
                ),
              ),
              if (service.badge != null)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: _kGold,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      service.badge!,
                      style: const TextStyle(
                        color: _kNavyDeep,
                        fontSize: 6.5,
                        fontWeight: FontWeight.w900,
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

// ═══════════════════════════════════════════════════════════════════════════
// 🛂 VOYAGE & FORMALITÉS
// ═══════════════════════════════════════════════════════════════════════════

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
    return _Glass(
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.assignment_ind_outlined, color: _kGold, size: 16),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'Voyage & Formalités',
                  style: TextStyle(
                    color: _kText,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: _kGold,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'GUIDE OFFICIEL',
                  style: TextStyle(
                    color: _kNavyDeep,
                    fontSize: 7.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          const Padding(
            padding: EdgeInsets.only(left: 23),
            child: Text(
              'Préparez votre voyage en toute sérénité',
              style: TextStyle(color: _kFaint, fontSize: 9.5),
            ),
          ),
          const SizedBox(height: 12),
          _FormalitiesCard(
            icon: Icons.gavel_outlined,
            iconColor: _kGold,
            title: 'Règles du Tournoi & du Stade',
            desc: 'Durée des matchs, VAR, fair-play, objets interdits et accès au stade.',
            chips: const ['VAR', 'Fair-play', 'Objets interdits'],
            cta: 'Lire les règles',
            onTap: onRules,
          ),
          const SizedBox(height: 8),
          _FormalitiesCard(
            icon: Icons.travel_explore_outlined,
            iconColor: _kGoldSoft,
            title: 'Visa & Entrée',
            desc: 'eVisa Kenya, Tanzanie, Ouganda. Documents à préparer selon votre passeport.',
            chips: const ['eVisa KE', 'eVisa TZ', 'eVisa UG'],
            cta: 'Vérifier mon visa',
            onTap: onVisa,
          ),
          const SizedBox(height: 8),
          _FormalitiesCard(
            icon: Icons.luggage_outlined,
            iconColor: _kGold,
            title: 'Douane & Bagages',
            desc: 'Devises à déclarer, bagages autorisés, médicaments et produits interdits.',
            chips: const ['Devises', 'Médicaments', 'Matériel'],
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
  final Color iconColor;
  final String title;
  final String desc;
  final List<String> chips;
  final String cta;
  final VoidCallback onTap;
  const _FormalitiesCard({
    required this.icon,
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
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: _Glass(
          blur: 0,
          radius: 12,
          padding: const EdgeInsets.all(10),
          tint: Colors.white.withOpacity(0.04),
          border: Colors.white.withOpacity(0.10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: iconColor.withOpacity(0.35)),
                ),
                child: Icon(icon, color: iconColor, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: _kText,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      desc,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _kMuted, fontSize: 10, height: 1.35),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: [
                        for (final c in chips)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: _kGlass,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: _kGlassBorder),
                            ),
                            child: Text(
                              c,
                              style: const TextStyle(
                                color: _kMuted,
                                fontSize: 8.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          cta,
                          style: const TextStyle(
                            color: _kGold,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 3),
                        const Icon(Icons.arrow_forward, color: _kGold, size: 12),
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
// ═══════════════════════════════════════════════════════════════════════════
// 💜 FAN ZONE GLASS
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
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => comingSoon('Fan Zone'),
        child: _Glass(
          radius: 20,
          blur: 18,
          border: _kGold.withOpacity(0.35),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _kGreen.withOpacity(0.35),
              _kNavy.withOpacity(0.40),
              _kSos.withOpacity(0.12),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: _kGlass,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _kGlassBorder),
                    ),
                    child: const Icon(Icons.groups_outlined, color: _kText, size: 18),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Fan Zone',
                    style: TextStyle(
                      color: _kText,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _kGold,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'Communauté · Fun',
                      style: TextStyle(
                        color: _kNavyDeep,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Spacer(),
                  const Icon(Icons.chevron_right, color: _kMuted, size: 18),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Rejoignez les supporters',
                style: TextStyle(
                  color: _kText,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Challenges, pronostics, jeux & photos live',
                style: TextStyle(color: _kMuted, fontSize: 10),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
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
      color: _kGlass,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kGlassBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: _kGold, size: 11),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  color: _kText,
                  fontSize: 9.5,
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
// 🎙️ TRADUCTEUR GLASS
// ═══════════════════════════════════════════════════════════════════════════

class _TranslatorBar extends StatelessWidget {
  final VoidCallback onTap;
  const _TranslatorBar({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: _Glass(
          radius: 18,
          blur: 16,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              const _MicButton(color: _kGlass, icon: Icons.mic_none_outlined, iconColor: _kText),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.translate, color: _kGold, size: 13),
                        SizedBox(width: 5),
                        Text(
                          'Traducteur',
                          style: TextStyle(
                            color: _kText,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Traduction en direct · 45 langues · Parlez ou tapez',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _kFaint, fontSize: 9),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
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
              const SizedBox(width: 10),
              const _MicButton(color: _kGold, icon: Icons.mic, iconColor: _kNavyDeep),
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
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: _kGlass,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _kGlassBorder),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: _kMuted,
          fontSize: 8,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _MicButton extends StatelessWidget {
  final Color color;
  final IconData icon;
  final Color iconColor;
  const _MicButton({
    required this.color,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: _kGlassBorder),
      ),
      child: Icon(icon, color: iconColor, size: 17),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎯 SHEET PRONOSTIC GLASS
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
        const SnackBar(content: Text('Pronostic enregistré. Bonne chance !')),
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
        _TeamFlagCircle(team: team, size: 42),
        const SizedBox(height: 5),
        Text(
          team?.shortName ?? '—',
          style: const TextStyle(
            color: _kText,
            fontWeight: FontWeight.w700,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: value > 0 ? () => onChanged(value - 1) : null,
              icon: const Icon(Icons.remove_circle_outline, size: 20),
              color: _kGold,
            ),
            Text(
              '$value',
              style: const TextStyle(
                color: _kText,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            IconButton(
              onPressed: value < 20 ? () => onChanged(value + 1) : null,
              icon: const Icon(Icons.add_circle_outline, size: 20),
              color: _kGold,
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _SheetHandle(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.emoji_events_outlined, color: _kGold, size: 16),
                  SizedBox(width: 6),
                  Text(
                    'Mon pronostic',
                    style: TextStyle(
                      color: _kText,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                DateFormat('EEE d MMM · HH:mm', 'fr_FR')
                    .format(widget.match.scheduledAt),
                style: const TextStyle(color: _kFaint, fontSize: 10.5),
              ),
              const SizedBox(height: 14),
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
                      color: _kGold,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      fontSize: 16,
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
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _kGold,
                    foregroundColor: _kNavyDeep,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _sending ? null : _submit,
                  child: _sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _kNavyDeep,
                          ),
                        )
                      : const Text(
                          'Valider mon pronostic',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Fermeture des pronostics au coup d\'envoi',
                style: TextStyle(color: _kFaint, fontSize: 9),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🛂 SHEET GUIDE — RÈGLES / VISA / DOUANE
// ═══════════════════════════════════════════════════════════════════════════

class _GuideSheet extends StatelessWidget {
  final _GuideType type;
  const _GuideSheet({required this.type});

  String get _title {
    switch (type) {
      case _GuideType.rules:
        return 'Règles du Tournoi & du Stade';
      case _GuideType.visa:
        return 'Visa & Entrée';
      case _GuideType.customs:
        return 'Douane & Bagages';
    }
  }

  String get _subtitle {
    switch (type) {
      case _GuideType.rules:
        return 'À respecter pour profiter du tournoi';
      case _GuideType.visa:
        return 'Vérifiez vos documents avant le départ';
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
              'Remplacements selon le règlement CAF en vigueur',
            ]
          },
          {
            'Fair-play & sécurité': [
              'Respect des supporters, des joueurs et des officiels',
              'Pas de fumigènes, pas de lasers, pas de drones',
              'Pas de banderoles haineuses ou politiques',
            ]
          },
          {
            'Accès au stade': [
              'Arrivée recommandée 2h avant le coup d\'envoi',
              'Billet + pièce d\'identité obligatoires',
              'Sac transparent recommandé, contrôle de sécurité à l\'entrée',
              'Bouteilles en verre, armes et objets tranchants interdits',
            ]
          },
        ];
      case _GuideType.visa:
        return [
          {
            'Documents de base': [
              'Passeport valide 6 mois après la date de retour',
              'Billet retour ou de continuation',
              'Preuve d\'hébergement et billet de match',
              'Assurance voyage recommandée',
            ]
          },
          {
            'Kenya': [
              'eVisa / ETA à demander en ligne au moins 3 jours avant',
              'Photo passeport et justificatif d\'hébergement requis',
            ]
          },
          {
            'Tanzanie': [
              'eVisa en ligne ou visa selon votre nationalité',
              'Vérifiez les conditions spécifiques à votre passeport',
            ]
          },
          {
            'Ouganda': [
              'eVisa en ligne',
              'Visa touristique Afrique de l\'Est possible pour voyages multiples Kenya - Ouganda - Rwanda',
            ]
          },
        ];
      case _GuideType.customs:
        return [
          {
            'Devises': [
              'Déclarez les montants supérieurs à 10 000 USD en équivalent',
              'Conservez les reçus de change',
            ]
          },
          {
            'Bagages autorisés': [
              'Vêtements, effets personnels et appareil photo amateur',
              'Médicaments avec ordonnance et en quantité raisonnable',
            ]
          },
          {
            'Interdits': [
              'Drogues, armes, contrefaçons',
              'Produits animaux ou végétaux non déclarés',
              'Produits dangereux ou inflammables',
            ]
          },
          {
            'Conseil': [
              'Conservez vos factures pour un éventuel remboursement de taxe',
              'Déclarez le matériel professionnel à l\'arrivée',
            ]
          },
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      heightFactor: 0.78,
      child: Column(
        children: [
          const _SheetHandle(),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 2, 18, 10),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _kGold.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _kGold.withOpacity(0.4)),
                  ),
                  child: Icon(_icon, color: _kGold, size: 19),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _title,
                        style: const TextStyle(
                          color: _kText,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        _subtitle,
                        style: const TextStyle(color: _kFaint, fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _kGlassBorder),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
              children: [
                for (final section in _sections) ...[
                  Text(
                    section.keys.first,
                    style: const TextStyle(
                      color: _kGold,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  for (final item in section.values.first)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            margin: const EdgeInsets.only(top: 5),
                            width: 5,
                            height: 5,
                            decoration: const BoxDecoration(
                              color: _kGold,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              item,
                              style: const TextStyle(
                                color: _kMuted,
                                fontSize: 11,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),
                ],
                _Glass(
                  blur: 0,
                  radius: 12,
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: const [
                      Icon(Icons.info_outline, color: _kGold, size: 15),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Informations indicatives. Vérifiez toujours les règles officielles CAF et les sites consulaires avant votre départ.',
                          style: TextStyle(color: _kFaint, fontSize: 9.5, height: 1.4),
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

// ═══════════════════════════════════════════════════════════════════════════
// 🧱 COMPOSANTS PARTAGÉS
// ═══════════════════════════════════════════════════════════════════════════

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      width: 36,
      height: 4,
      decoration: BoxDecoration(
        color: _kGlassBorder,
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
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: _kGlass,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _kGlassBorder),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: _kGold,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              label,
              style: const TextStyle(color: _kFaint, fontSize: 9.5),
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
    return _Glass(
      blur: 0,
      radius: 12,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      tint: _kLive.withOpacity(0.12),
      border: _kLive.withOpacity(0.40),
      child: Row(
        children: [
          const Icon(Icons.wifi_off, color: _kLive, size: 15),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: _kMuted, fontSize: 10),
            ),
          ),
          TextButton(
            onPressed: onDismiss,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'OK',
              style: TextStyle(color: _kLive, fontWeight: FontWeight.w700, fontSize: 11),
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
    return _Glass(
      radius: 20,
      blur: 18,
      tint: _kNavy.withOpacity(0.55),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: _kGlass,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: _kGlassBorder),
                ),
                child: const Center(
                  child: Text(
                    'CAF',
                    style: TextStyle(
                      color: _kGold,
                      fontWeight: FontWeight.w900,
                      fontSize: 8.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'THIX HUB · PAMOJA',
                      style: TextStyle(
                        color: _kText,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.4,
                      ),
                    ),
                    Text(
                      'Plateforme des supporters · AFCON 2027',
                      style: TextStyle(color: _kFaint, fontSize: 9.5),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: _kGold,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  '2027',
                  style: TextStyle(
                    color: _kNavyDeep,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(height: 1, color: _kGlassBorder),
          const SizedBox(height: 10),
          const Text(
            'Kenya · Tanzanie · Ouganda  |  19 juin – 18 juillet 2027\n'
            'Contenu officiel CAF, données en direct et services pour les supporters.',
            style: TextStyle(color: _kFaint, fontSize: 9.5, height: 1.5),
          ),
          const SizedBox(height: 6),
          const Text(
            'THIX HUB  x  SONATHIX GROUP',
            style: TextStyle(
              color: _kGold,
              fontSize: 8.5,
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
  if (diff.inMinutes < 1) return 'À l\'instant';
  if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'Il y a ${diff.inHours} h';
  return 'Il y a ${diff.inDays} j';
}
