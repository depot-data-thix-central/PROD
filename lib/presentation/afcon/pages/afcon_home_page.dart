// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/afcon_home_page.dart
// 🏠 HUB CAN 2027 « PAMOJA » — Design officiel CLAIR (Kenya · Tanzanie · Ouganda)
// ─ Fond blanc aux couleurs des 3 pays · verre dépoli blanc · charte CAF
// ─ Hero banner auto-scroll (photos éditables par l'ADMIN)
// ─ Services sans cadre · Barre de navigation (Traducteur au centre)
// ─ Aucun noir · zéro Timer de données (loop live du notifier)
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';

import '../core/afcon_hero_settings.dart';
import '../core/afcon_hub_theme.dart';
import '../models/afcon_models.dart';
import '../providers/afcon_match_provider.dart';
import '../providers/afcon_news_provider.dart';
import '../widgets/afcon_hero_admin_sheet.dart';
import 'afcon_matches_page.dart' show AfconSearchSheet;
import 'matches/match_detail_page.dart';
import 'matches/match_schedule_page.dart';
import 'news/afcon_news_detail_page.dart';
import 'stadiums/stadium_map_page.dart';

// ─── Charte officielle CAN 2027 (vert · rouge · jaune · cyan · orange) ───
const _kGreen = Color(0xFF006B3F); // vert officiel
const _kGreenDeep = Color(0xFF0B4D33); // vert profond (remplace le noir)
const _kLime = Color(0xFF1FCF4A);
const _kYellow = Color(0xFFFFD500);
const _kRed = Color(0xFFE5322D);
const _kOrange = Color(0xFFFF8F1F);
const _kCyan = Color(0xFF19B9E8);

const _kText = Color(0xFF0B3B2B);
const _kMuted = Color(0xFF4A6A5C);
const _kFaint = Color(0xFF8AA196);
const _kGlassFill = Color(0xB8FFFFFF); // blanc 72 %
const _kGlassBorder = Color(0xE6FFFFFF); // blanc 90 %
const _kLine = Color(0x1F006B3F); // vert 12 %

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

  final ScrollController _scroll = ScrollController();
  final AfconHeroController _hero = AfconHeroController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(
      () => ref.read(afconNotifierProvider.notifier).ensureLoaded(),
    );
    unawaited(_hero.loadSettings());
    unawaited(_hero.refreshAdmin());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _livePulse.dispose();
    _scroll.dispose();
    _hero.dispose();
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
      unawaited(_hero.refreshAdmin());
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
    HapticFeedback.selectionClick();
    final cb = widget.onOpenTranslator;
    if (cb != null) {
      cb();
    } else {
      _comingSoon('Traducteur');
    }
  }

  void _openDiscover() {
    HapticFeedback.selectionClick();
    final cb = widget.onOpenDiscover;
    if (cb != null) {
      cb();
    } else {
      _push(const StadiumMapPage());
    }
  }

  void _goHome() {
    HapticFeedback.selectionClick();
    if (_scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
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
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            const Positioned.fill(child: _PageBackground()),
            RefreshIndicator(
              color: _kGreen,
              backgroundColor: Colors.white,
              onRefresh: () =>
                  ref.read(afconNotifierProvider.notifier).refreshMatches(),
              child: CustomScrollView(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  _buildAppBar(unread),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 🖼️ HERO BANNER AUTO-SCROLL (photos éditables ADMIN)
                          AnimatedBuilder(
                            animation: _hero,
                            builder: (context, _) => _HeroBanner(
                              hero: _hero,
                              onAbout: () => _showAboutSheet(state),
                              onEdit: () =>
                                  AfconHeroAdminSheet.show(context, _hero),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _HostsStrip(
                            state: state,
                            onTap: (teamId) => _openSchedule(teamId: teamId),
                          ),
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
                          const SizedBox(height: 18),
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
                          const SizedBox(height: 18),
                          _ServicesPanel(
                            onMatchs: _openSchedule,
                            onNavette: () => _push(const StadiumMapPage()),
                            onMedical: _openMedical,
                            onAlertInfo: _showNewsSheet,
                            onTickets: () =>
                                _comingSoon('Billetterie Officielle'),
                            comingSoon: _comingSoon,
                          ),
                          const SizedBox(height: 14),
                          _FanZoneBanner(
                            onPronostics: () => _showPredictionSheet(state),
                            comingSoon: _comingSoon,
                          ),
                          const SizedBox(height: 130),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // 🧭 BARRE DE NAVIGATION (Traducteur au centre)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: _AfconNavBar(
                    onHome: _goHome,
                    onAfcon: _openSchedule,
                    onTranslator: _openTranslator,
                    onDiscover: _openDiscover,
                    onSos: _openSos,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🎨 HEADER BLANC VERRE DÉPOLI
  // ═════════════════════════════════════════════════════════════════════

  SliverAppBar _buildAppBar(int unread) {
    return SliverAppBar(
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 60,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      titleSpacing: 16,
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.74),
              border: const Border(bottom: BorderSide(color: _kLine)),
            ),
          ),
        ),
      ),
      title: Row(
        children: [
          const _CafLogo(size: 36),
          const SizedBox(width: 10),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'CAN 2027',
                style: TextStyle(
                  color: _kText,
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  letterSpacing: 0.3,
                ),
              ),
              Text(
                'Kenya · Tanzanie · Ouganda',
                style: TextStyle(
                  color: _kGreen,
                  fontWeight: FontWeight.w700,
                  fontSize: 9,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          constraints: const BoxConstraints.tightFor(width: 38, height: 38),
          padding: EdgeInsets.zero,
          icon: const Icon(Icons.search_rounded, color: _kText, size: 22),
          onPressed: _showSearch,
        ),
        Badge(
          isLabelVisible: unread > 0,
          label: Text('${unread > 99 ? '99+' : unread}'),
          backgroundColor: _kRed,
          child: IconButton(
            constraints: const BoxConstraints.tightFor(width: 38, height: 38),
            padding: EdgeInsets.zero,
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: _kText,
              size: 22,
            ),
            onPressed: _showNewsSheet,
          ),
        ),
        const SizedBox(width: 10),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // 📰 SHEET NEWS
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
                      Icon(Icons.campaign_rounded, color: _kGreen, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Alert Info & Actualités',
                        style: TextStyle(
                          color: _kText,
                          fontSize: 14.5,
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
                              const Divider(color: _kLine, height: 1),
                          itemBuilder: (_, i) {
                            final n = news[i];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                n.isBreakingNews
                                    ? Icons.flash_on_rounded
                                    : Icons.article_outlined,
                                color: n.isBreakingNews ? _kRed : _kGreen,
                                size: 22,
                              ),
                              title: Text(
                                n.sanitizedTitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _kText,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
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
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  AfconTournament.tagline,
                  style: TextStyle(
                    color: _kGreen,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _AboutStat(value: teams, label: 'Équipes', color: _kGreen),
                    _AboutStat(value: '3', label: 'Pays hôtes', color: _kRed),
                    _AboutStat(value: stadiums, label: 'Stades', color: _kOrange),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Kenya · Tanzanie · Ouganda\n'
                  '19 juin – 18 juillet 2027\n'
                  '« Pamoja » signifie « Ensemble » en swahili.',
                  style: TextStyle(color: _kMuted, fontSize: 11.5, height: 1.6),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _kGreen,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      _openSchedule();
                    },
                    icon: const Icon(Icons.calendar_month_rounded, size: 17),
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
  // 🎯 SHEET PRONOSTIC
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
// 🌍 FOND BLANC — motifs des 3 pays (Kenya · Tanzanie · Ouganda)
// ═══════════════════════════════════════════════════════════════════════════

class _PageBackground extends StatelessWidget {
  const _PageBackground();

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(painter: _TriNationPainter(), size: Size.infinite),
      ),
    );
  }
}

class _TriNationPainter extends CustomPainter {
  const _TriNationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Base blanche + halo vert très doux en haut
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.45),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_kGreen.withOpacity(0.08), Colors.white.withOpacity(0)],
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.45)),
    );

    // 🇰🇪 KENYA — bouclier masaï (haut droite)
    canvas.save();
    canvas.translate(w * 0.92, h * 0.12);
    canvas.rotate(-0.45);
    final shield = Rect.fromCenter(
      center: Offset.zero,
      width: w * 0.66,
      height: h * 0.20,
    );
    canvas.drawOval(shield, Paint()..color = _kRed.withOpacity(0.11));
    canvas.drawOval(
      shield.deflate(w * 0.045),
      Paint()..color = _kGreen.withOpacity(0.10),
    );
    canvas.drawOval(
      shield.deflate(w * 0.11),
      Paint()..color = Colors.white.withOpacity(0.55),
    );
    canvas.restore();

    // 🇹🇿 TANZANIE — bande diagonale vert / jaune / cyan (gauche)
    canvas.save();
    canvas.translate(-w * 0.15, h * 0.46);
    canvas.rotate(-0.38);
    final bandW = w * 1.4;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, bandW, h * 0.045),
      Paint()..color = _kLime.withOpacity(0.11),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.045, bandW, h * 0.010),
      Paint()..color = _kYellow.withOpacity(0.20),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.055, bandW, h * 0.045),
      Paint()..color = _kCyan.withOpacity(0.11),
    );
    canvas.restore();

    // 🇺🇬 OUGANDA — rayures + cercle (bas)
    canvas.save();
    canvas.translate(-w * 0.05, h * 0.80);
    canvas.rotate(0.09);
    final stripeW = w * 1.2;
    final stripeH = h * 0.026;
    final colors = <Color>[
      _kYellow.withOpacity(0.16),
      _kRed.withOpacity(0.11),
      _kGreen.withOpacity(0.09),
      _kYellow.withOpacity(0.12),
    ];
    for (var i = 0; i < colors.length; i++) {
      canvas.drawRect(
        Rect.fromLTWH(0, i * stripeH, stripeW, stripeH),
        Paint()..color = colors[i],
      );
    }
    canvas.restore();
    final c = Offset(w * 0.86, h * 0.90);
    canvas.drawCircle(c, w * 0.17, Paint()..color = _kYellow.withOpacity(0.10));
    canvas.drawCircle(
      c,
      w * 0.17,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = _kRed.withOpacity(0.12),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧊 VERRE DÉPOLI BLANC — panneau réutilisable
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
    this.radius = 22,
    this.blur = 18,
    this.tint = _kGlassFill,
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
        border: Border.all(color: border, width: 1.2),
      ),
      child: child,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: [
          BoxShadow(
            color: _kGreen.withOpacity(0.07),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: blur <= 0
          ? ClipRRect(borderRadius: r, child: panel)
          : ClipRRect(
              borderRadius: r,
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                child: panel,
              ),
            ),
    );
  }
}

/// Coque blanche verre dépoli des bottom sheets.
class _SheetShell extends StatelessWidget {
  final Widget child;
  final double? heightFactor;
  const _SheetShell({required this.child, this.heightFactor});

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          height: heightFactor != null ? h * heightFactor! : null,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.95),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
            border: const Border(top: BorderSide(color: _kLine)),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        width: 38,
        height: 4,
        decoration: BoxDecoration(
          color: _kGreen.withOpacity(0.25),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

class _CafLogo extends StatelessWidget {
  final double size;
  const _CafLogo({required this.size});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.28),
      child: Image.asset(
        'assets/images/afcon/caf_can2027.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_kGreen, _kGreenDeep],
            ),
          ),
          child: Icon(Icons.emoji_events_rounded,
              color: _kYellow, size: size * 0.55),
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
        Container(
          width: 4,
          height: 30,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_kGreen, _kYellow, _kRed],
            ),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _kText,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(color: _kFaint, fontSize: 10),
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
                  color: _kGreen,
                  fontWeight: FontWeight.w800,
                  fontSize: 11.5,
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: _kGreen, size: 16),
            ],
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🖼️ HERO BANNER — auto-scroll, photos éditables par l'ADMIN
// ═══════════════════════════════════════════════════════════════════════════

class _HeroBanner extends StatefulWidget {
  final AfconHeroController hero;
  final VoidCallback onAbout;
  final VoidCallback onEdit;
  const _HeroBanner({
    required this.hero,
    required this.onAbout,
    required this.onEdit,
  });

  @override
  State<_HeroBanner> createState() => _HeroBannerState();
}

class _HeroBannerState extends State<_HeroBanner> with WidgetsBindingObserver {
  static const double _kHeight = 226;
  static const int _kDefaultSlides = 3; // Kenya · Tanzanie · Ouganda

  final PageController _pc = PageController();
  Timer? _timer;
  int _page = 0;
  bool _visible = true;
  int _lastCount = -1;
  int _lastInterval = -1;

  int get _count {
    final n = widget.hero.settings.images.length;
    return n == 0 ? _kDefaultSlides : n;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant _HeroBanner old) {
    super.didUpdateWidget(old);
    _syncTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _pc.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _visible = state == AppLifecycleState.resumed;
    _restart();
  }

  void _syncTimer() {
    final count = _count;
    final interval = widget.hero.settings.intervalSeconds;
    if (count == _lastCount && interval == _lastInterval) return;
    _lastCount = count;
    _lastInterval = interval;
    if (_page >= count) {
      _page = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pc.hasClients) _pc.jumpToPage(0);
      });
    }
    _restart();
  }

  void _restart() {
    _timer?.cancel();
    _timer = null;
    final count = _count;
    if (!_visible || count < 2) return;
    _timer = Timer.periodic(
      Duration(seconds: widget.hero.settings.intervalSeconds),
      (_) {
        if (!mounted || !_pc.hasClients) return;
        final next = (_page + 1) % count;
        _pc.animateToPage(
          next,
          duration: const Duration(milliseconds: 750),
          curve: Curves.easeInOutCubic,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.hero.settings;
    final images = s.images;
    final count = _count;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: _kGreen.withOpacity(0.22),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: SizedBox(
          height: _kHeight,
          child: Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                controller: _pc,
                itemCount: count,
                onPageChanged: (i) {
                  setState(() => _page = i);
                  _restart(); // repart de zéro après un swipe manuel
                },
                itemBuilder: (_, i) => images.isEmpty
                    ? _DefaultSlide(index: i)
                    : _PhotoSlide(url: images[i], contain: s.fitContain),
              ),
              // Pastille officielle (verre blanc)
              Positioned(
                top: 12,
                left: 12,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.80),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _kGlassBorder),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified_rounded, color: _kGreen, size: 12),
                          SizedBox(width: 4),
                          Text(
                            'OFFICIEL · CAF',
                            style: TextStyle(
                              color: _kText,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // ✏️ Édition — ADMIN uniquement
              if (widget.hero.isAdmin)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Semantics(
                    button: true,
                    label: 'Modifier les photos du hero banner (admin)',
                    child: GestureDetector(
                      onTap: widget.onEdit,
                      child: ClipOval(
                        child: BackdropFilter(
                          filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.85),
                              shape: BoxShape.circle,
                              border: Border.all(color: _kGlassBorder),
                            ),
                            child: const Icon(
                              Icons.add_photo_alternate_rounded,
                              color: _kGreen,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              // CTA « En savoir plus »
              Positioned(
                right: 12,
                bottom: 26,
                child: GestureDetector(
                  onTap: widget.onAbout,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: _kYellow,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'En savoir plus',
                          style: TextStyle(
                            color: _kGreenDeep,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            color: _kGreenDeep, size: 15),
                      ],
                    ),
                  ),
                ),
              ),
              // Points de pagination
              if (count > 1)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 9,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < count; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 2.5),
                          width: i == _page ? 20 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: i == _page
                                ? _kYellow
                                : Colors.white.withOpacity(0.70),
                            borderRadius: BorderRadius.circular(3),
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
}

/// Dégradé vert officiel (jamais de noir) pour la lisibilité du texte.
class _SlideShade extends StatelessWidget {
  const _SlideShade();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0.30, 1.0],
            colors: [
              _kGreenDeep.withOpacity(0.0),
              _kGreenDeep.withOpacity(0.86),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlideText extends StatelessWidget {
  final String title;
  final String subtitle;
  const _SlideText({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 16,
      right: 150,
      bottom: 28,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
              letterSpacing: -0.3,
              height: 1.05,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withOpacity(0.92),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoSlide extends StatelessWidget {
  final String url;
  final bool contain;
  const _PhotoSlide({required this.url, required this.contain});

  Widget _img(BoxFit fit) => CachedNetworkImage(
        imageUrl: url,
        fit: fit,
        alignment: Alignment.center,
        filterQuality: FilterQuality.high, // qualité d'origine, aucun zoom
        fadeInDuration: const Duration(milliseconds: 300),
        placeholder: (_, __) => Container(color: _kGreen.withOpacity(0.10)),
        errorWidget: (_, __, ___) => Container(
          color: _kGreen.withOpacity(0.10),
          child: const Icon(Icons.broken_image_rounded, color: _kFaint),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (contain) ...[
          Transform.scale(
            scale: 1.12,
            // ✅ FIX : ImageFiltered est un WIDGET Flutter (pas dans dart:ui)
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 26, sigmaY: 26),
              child: _img(BoxFit.cover),
            ),
          ),
          _img(BoxFit.contain),
        ] else
          _img(BoxFit.cover),
        const _SlideShade(),
        const _SlideText(
          title: 'AFCON 2027 · PAMOJA',
          subtitle: AfconTournament.tagline,
        ),
      ],
    );
  }
}

class _DefaultSlide extends StatelessWidget {
  final int index;
  const _DefaultSlide({required this.index});

  static const _titles = <String>[
    'Nairobi · Kenya',
    'Dar es Salaam · Tanzanie',
    'Kampala · Ouganda',
  ];

  @override
  Widget build(BuildContext context) {
    final i = index % 3;
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: _FlagArtPainter(i)),
        const _SlideShade(),
        _SlideText(
          title: 'AFCON 2027 PAMOJA',
          subtitle: '${_titles[i]}\n19 juin – 18 juillet 2027',
        ),
      ],
    );
  }
}

/// Aplats inspirés des drapeaux — SANS noir (remplacé par le vert profond).
class _FlagArtPainter extends CustomPainter {
  final int index; // 0 Kenya · 1 Tanzanie · 2 Ouganda
  const _FlagArtPainter(this.index);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    Paint p(Color c) => Paint()..color = c;

    if (index == 0) {
      // 🇰🇪 Kenya : vert profond / rouge / vert, liserés blancs, bouclier masaï
      canvas.drawRect(Rect.fromLTWH(0, 0, w, h * 0.34), p(_kGreenDeep));
      canvas.drawRect(Rect.fromLTWH(0, h * 0.34, w, h * 0.32), p(_kRed));
      canvas.drawRect(
          Rect.fromLTWH(0, h * 0.66, w, h * 0.34), p(const Color(0xFF00A650)));
      canvas.drawRect(Rect.fromLTWH(0, h * 0.325, w, h * 0.02), p(Colors.white));
      canvas.drawRect(Rect.fromLTWH(0, h * 0.655, w, h * 0.02), p(Colors.white));
      final c = Offset(w * 0.74, h * 0.45);
      final shield = Rect.fromCenter(center: c, width: w * 0.20, height: h * 0.66);
      canvas.drawOval(shield, p(Colors.white));
      canvas.drawOval(shield.deflate(5), p(_kRed));
      canvas.drawOval(
        Rect.fromCenter(center: c, width: w * 0.08, height: h * 0.30),
        p(_kGreenDeep),
      );
      final line = Paint()
        ..color = Colors.white
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(c.dx, h * 0.08), Offset(c.dx, h * 0.84), line);
      canvas.drawLine(Offset(w * 0.60, h * 0.45), Offset(w * 0.88, h * 0.45), line);
    } else if (index == 1) {
      // 🇹🇿 Tanzanie : vert / cyan + bande diagonale jaune
      canvas.drawRect(Offset.zero & size, p(const Color(0xFF1EB53A)));
      final blue = Path()
        ..moveTo(w, 0)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(blue, p(const Color(0xFF00A3DD)));
      canvas.save();
      canvas.clipRect(Offset.zero & size);
      final a = Offset(-w * 0.05, h * 1.05);
      final b = Offset(w * 1.05, -h * 0.05);
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = _kYellow
          ..strokeWidth = h * 0.62
          ..strokeCap = StrokeCap.butt,
      );
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = _kGreenDeep
          ..strokeWidth = h * 0.46
          ..strokeCap = StrokeCap.butt,
      );
      canvas.restore();
    } else {
      // 🇺🇬 Ouganda : 6 bandes + cercle (grue stylisée)
      final cols = <Color>[
        _kGreenDeep,
        _kYellow,
        _kRed,
        _kGreenDeep,
        _kYellow,
        _kRed,
      ];
      final bh = h / 6;
      for (var i = 0; i < 6; i++) {
        canvas.drawRect(Rect.fromLTWH(0, i * bh, w, bh), p(cols[i]));
      }
      final c = Offset(w * 0.74, h * 0.46);
      canvas.drawCircle(c, h * 0.30, p(Colors.white));
      canvas.drawCircle(c, h * 0.255, p(const Color(0xFFEDEDED)));
      // tête de grue
      final bird = Path()
        ..moveTo(c.dx - h * 0.10, c.dy + h * 0.12)
        ..quadraticBezierTo(
            c.dx - h * 0.12, c.dy - h * 0.14, c.dx + h * 0.02, c.dy - h * 0.12)
        ..lineTo(c.dx + h * 0.16, c.dy - h * 0.04)
        ..lineTo(c.dx + h * 0.02, c.dy - h * 0.02)
        ..quadraticBezierTo(
            c.dx + h * 0.04, c.dy + h * 0.08, c.dx + h * 0.02, c.dy + h * 0.16)
        ..close();
      canvas.drawPath(bird, p(_kGreenDeep));
      canvas.drawCircle(
          Offset(c.dx + h * 0.0, c.dy - h * 0.08), h * 0.014, p(Colors.white));
    }
  }

  @override
  bool shouldRepaint(covariant _FlagArtPainter old) => old.index != index;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏳️ PAYS HÔTES — bandeau compact
// ═══════════════════════════════════════════════════════════════════════════

class _HostsStrip extends StatelessWidget {
  final AfconState state;
  final void Function(String? teamId) onTap;
  const _HostsStrip({required this.state, required this.onTap});

  static const Map<AfconCountry, String> _hostIso = {
    AfconCountry.kenya: 'ke',
    AfconCountry.tanzania: 'tz',
    AfconCountry.uganda: 'ug',
  };

  String _city(AfconCountry c) {
    if (c == AfconCountry.tanzania) return 'Dar es Salaam';
    if (c == AfconCountry.kenya) return 'Nairobi';
    return 'Kampala';
  }

  @override
  Widget build(BuildContext context) {
    return _Glass(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final e in _hostIso.entries)
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                String? teamId;
                for (final t in state.teamsById.values) {
                  if (t.country == e.key) {
                    teamId = t.id;
                    break;
                  }
                }
                onTap(teamId);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                child: Column(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: Colors.white, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: _kGreen.withOpacity(0.18),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: CachedNetworkImage(
                          imageUrl: 'https://flagcdn.com/w160/${e.value}.png',
                          width: 46,
                          height: 30,
                          fit: BoxFit.cover,
                          placeholder: (_, __) =>
                              Container(width: 46, height: 30, color: _kLine),
                          errorWidget: (_, __, ___) => SizedBox(
                            width: 46,
                            height: 30,
                            child: Center(
                              child: Text(
                                e.key.flagEmoji,
                                style: const TextStyle(fontSize: 18),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      e.key.label,
                      style: const TextStyle(
                        color: _kText,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      _city(e.key),
                      style: const TextStyle(color: _kFaint, fontSize: 8.5),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📢 ALERT INFO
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
      radius: 20,
      padding: const EdgeInsets.all(12),
      border: _kYellow.withOpacity(0.70),
      tint: const Color(0xCCFFF9DB),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: _kYellow,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.campaign_rounded, color: _kGreenDeep, size: 20),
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
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: _kRed,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: _kGreen.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'OFFICIEL',
                        style: TextStyle(
                          color: _kGreen,
                          fontSize: 7.5,
                          fontWeight: FontWeight.w900,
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
                    fontSize: 10.5,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: _kGreen,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onTap,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                child: Row(
                  children: [
                    Text(
                      'Voir plus',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded,
                        color: Colors.white, size: 14),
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

class _ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;
  const _ErrorBanner({required this.message, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return _Glass(
      blur: 0,
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      tint: const Color(0xFFFFEDEC),
      border: _kRed.withOpacity(0.35),
      child: Row(
        children: [
          const Icon(Icons.wifi_off_rounded, color: _kRed, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: _kMuted, fontSize: 10.5),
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
              style: TextStyle(
                color: _kRed,
                fontWeight: FontWeight.w800,
                fontSize: 11.5,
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
      return SizedBox(
        width: double.infinity,
        child: _Glass(
          child: Column(
            children: [
              const Icon(Icons.event_available_rounded, color: _kGreen, size: 30),
              const SizedBox(height: 8),
              const Text(
                'Programme en cours de publication',
                style: TextStyle(
                  color: _kText,
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 3),
              const Text(
                'Le calendrier officiel sera publié par la CAF.',
                style: TextStyle(color: _kFaint, fontSize: 10.5),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: onOpenSchedule,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _kGreen,
                  side: BorderSide(color: _kGreen.withOpacity(0.45)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                  textStyle: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                child: const Text('Voir le calendrier'),
              ),
            ],
          ),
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
      borderRadius: BorderRadius.circular(22),
      child: _Glass(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            // Bandeau compétition
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _kGreen.withOpacity(0.12),
                    _kYellow.withOpacity(0.14),
                    _kRed.withOpacity(0.08),
                  ],
                ),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(21)),
                border: const Border(bottom: BorderSide(color: _kLine)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.sports_soccer_rounded,
                      color: _kGreen, size: 14),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'CAN 2027 · ${m.stage.label.toUpperCase()}',
                      style: const TextStyle(
                        color: _kText,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  if (isLive)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: _kRed,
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
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: _kRed
                                      .withOpacity(0.4 + livePulse.value * 0.6),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Text(
                              'LIVE',
                              style: TextStyle(
                                color: _kRed,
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
                            fontSize: 20,
                          ),
                        ),
                        Text(
                          "${m.currentMinute ?? 0}'",
                          style: const TextStyle(
                            color: _kRed,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ] else if (isFinished) ...[
                        Text(
                          m.displayScore,
                          style: const TextStyle(
                            color: _kText,
                            fontWeight: FontWeight.w900,
                            fontSize: 21,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Terminé',
                          style: TextStyle(
                            color: _kGreen,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ] else ...[
                        const Text(
                          'VS',
                          style: TextStyle(
                            color: _kRed,
                            fontWeight: FontWeight.w900,
                            fontStyle: FontStyle.italic,
                            fontSize: 21,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.schedule_rounded,
                                color: _kFaint, size: 13),
                            const SizedBox(width: 4),
                            Text(
                              time,
                              style: const TextStyle(
                                color: _kMuted,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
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
              padding: const EdgeInsets.fromLTRB(14, 10, 10, 11),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_dayLabel(m.scheduledAt)} · $time '
                      '${AfconTournament.timeZone} · $venue',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _kMuted,
                        fontSize: 10,
                        height: 1.35,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: isLive ? _kRed : _kGreen,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => onOpen(m.id),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 9),
                        child: Row(
                          children: [
                            Text(
                              isFinished ? 'Voir le match' : 'Suivre en direct',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.play_circle_fill_rounded,
                                color: Colors.white, size: 15),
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
        _TeamFlagCircle(team: team, size: 50),
        const SizedBox(height: 6),
        Text(
          (team?.shortName ?? '—').toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _kText,
            fontWeight: FontWeight.w900,
            fontSize: 11.5,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          team?.name ?? 'À confirmer',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _kFaint, fontSize: 9),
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
        color: Colors.white,
        border: Border.all(color: _kGreen.withOpacity(0.25), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _kGreen.withOpacity(0.12),
            blurRadius: 10,
            offset: const Offset(0, 4),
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

// ═══════════════════════════════════════════════════════════════════════════
// 🧩 SERVICES ESSENTIELS — icônes SANS cadre carré (cercle coloré + libellé)
// ═══════════════════════════════════════════════════════════════════════════

class _Service {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? badge;
  const _Service(
    this.icon,
    this.color,
    this.title,
    this.subtitle,
    this.onTap, {
    this.badge,
  });
}

class _ServicesPanel extends StatelessWidget {
  final VoidCallback onMatchs;
  final VoidCallback onNavette;
  final VoidCallback onMedical;
  final VoidCallback onAlertInfo;
  final VoidCallback onTickets;
  final void Function(String) comingSoon;
  const _ServicesPanel({
    required this.onMatchs,
    required this.onNavette,
    required this.onMedical,
    required this.onAlertInfo,
    required this.onTickets,
    required this.comingSoon,
  });

  @override
  Widget build(BuildContext context) {
    final services = <_Service>[
      _Service(Icons.sports_soccer_rounded, _kGreen, 'Matchs & Calendrier',
          'Résultats & programme', onMatchs),
      _Service(Icons.confirmation_number_rounded, _kRed, 'Billetterie',
          'Billets officiels', onTickets,
          badge: 'Officiel'),
      _Service(Icons.apartment_rounded, _kCyan, 'Logement & Hôtels',
          'Partenaires officiels', () => comingSoon('Logement & Hôtels')),
      _Service(Icons.directions_bus_rounded, _kOrange, 'Navette & Itinéraire',
          'Stades & transports', onNavette),
      _Service(Icons.park_rounded, _kLime, 'Guide Tourisme',
          'Safaris & visites', () => comingSoon('Guide Tourisme')),
      _Service(Icons.medical_services_rounded, _kRed, 'Centre Médical',
          'Urgences & soins', onMedical),
      _Service(Icons.restaurant_rounded, _kOrange, 'Restaurants',
          'Gastronomie locale', () => comingSoon('Restaurants & Gastronomie')),
      _Service(Icons.shopping_bag_rounded, _kGreen, 'AFCON Shop',
          'Produits officiels', () => comingSoon('AFCON Shop')),
      _Service(Icons.campaign_rounded, _kCyan, 'Alert Info',
          'Infos officielles', onAlertInfo),
    ];

    return _Glass(
      radius: 24,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                const Icon(Icons.grid_view_rounded, color: _kGreen, size: 17),
                const SizedBox(width: 7),
                const Expanded(
                  child: Text(
                    'Services Essentiels',
                    style: TextStyle(
                      color: _kText,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _kGreen.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    '9 SERVICES',
                    style: TextStyle(
                      color: _kGreen,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            mainAxisSpacing: 6,
            crossAxisSpacing: 4,
            childAspectRatio: 0.98,
            children: [for (final s in services) _ServiceItem(service: s)],
          ),
        ],
      ),
    );
  }
}

class _ServiceItem extends StatelessWidget {
  final _Service service;
  const _ServiceItem({required this.service});

  @override
  Widget build(BuildContext context) {
    final c = service.color;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        service.onTap();
      },
      borderRadius: BorderRadius.circular(18),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [c.withOpacity(0.10), c.withOpacity(0.22)],
                  ),
                  border: Border.all(color: c.withOpacity(0.28)),
                ),
                child: Icon(service.icon, color: c, size: 24),
              ),
              if (service.badge != null)
                Positioned(
                  top: -4,
                  right: -12,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: _kYellow,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      service.badge!,
                      style: const TextStyle(
                        color: _kGreenDeep,
                        fontSize: 7,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            service.title,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _kText,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            service.subtitle,
            maxLines: 1,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _kFaint, fontSize: 8.5, height: 1.1),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 💚 FAN ZONE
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
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () => comingSoon('Fan Zone'),
      child: _Glass(
        radius: 24,
        border: _kGreen.withOpacity(0.30),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _kLime.withOpacity(0.20),
            Colors.white.withOpacity(0.80),
            _kYellow.withOpacity(0.22),
          ],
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
                    color: _kGreen.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.groups_rounded,
                      color: _kGreen, size: 19),
                ),
                const SizedBox(width: 9),
                const Text(
                  'Fan Zone',
                  style: TextStyle(
                    color: _kText,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: _kYellow,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Text(
                    'Communauté · Fun',
                    style: TextStyle(
                      color: _kGreenDeep,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const Spacer(),
                const Icon(Icons.chevron_right_rounded, color: _kMuted, size: 20),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Rejoignez les supporters',
              style: TextStyle(
                color: _kText,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Challenges, pronostics, jeux & photos live',
              style: TextStyle(color: _kMuted, fontSize: 10.5),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _FanChip(
                  icon: Icons.emoji_events_rounded,
                  label: 'Pronostics',
                  onTap: onPronostics,
                ),
                _FanChip(
                  icon: Icons.photo_camera_rounded,
                  label: 'Photos des fans',
                  onTap: () => comingSoon('Photos des fans'),
                ),
                _FanChip(
                  icon: Icons.chat_bubble_rounded,
                  label: 'Chat supporters',
                  onTap: () => comingSoon('Chat supporters'),
                ),
              ],
            ),
          ],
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
      color: Colors.white.withOpacity(0.85),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kGreen.withOpacity(0.22)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: _kGreen, size: 13),
              const SizedBox(width: 5),
              Text(
                label,
                style: const TextStyle(
                  color: _kText,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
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
// 🧭 BARRE DE NAVIGATION — Accueil · AFCON · Traducteur · Découvrir · SOS
// ═══════════════════════════════════════════════════════════════════════════

class _AfconNavBar extends StatelessWidget {
  final VoidCallback onHome;
  final VoidCallback onAfcon;
  final VoidCallback onTranslator;
  final VoidCallback onDiscover;
  final VoidCallback onSos;
  const _AfconNavBar({
    required this.onHome,
    required this.onAfcon,
    required this.onTranslator,
    required this.onDiscover,
    required this.onSos,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: _kGreen.withOpacity(0.20),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            height: 68,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.93),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: _kGlassBorder, width: 1.2),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _NavItem(
                    icon: Icons.home_rounded,
                    label: 'Accueil',
                    color: _kGreen,
                    onTap: onHome,
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    icon: Icons.emoji_events_rounded,
                    label: 'AFCON',
                    color: _kMuted,
                    onTap: onAfcon,
                  ),
                ),
                Expanded(child: _NavCenter(onTap: onTranslator)),
                Expanded(
                  child: _NavItem(
                    icon: Icons.location_on_rounded,
                    label: 'Découvrir',
                    color: _kMuted,
                    onTap: onDiscover,
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    icon: Icons.notifications_active_rounded,
                    label: 'SOS',
                    color: _kRed,
                    onTap: onSos,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _NavItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 25),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bouton central surélevé : le TRADUCTEUR.
class _NavCenter extends StatelessWidget {
  final VoidCallback onTap;
  const _NavCenter({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Traducteur',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Transform.translate(
          offset: const Offset(0, -12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_kLime, _kGreen],
                  ),
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: _kGreen.withOpacity(0.40),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(Icons.mic_rounded, color: Colors.white, size: 24),
              ),
              const SizedBox(height: 3),
              const Text(
                'Traducteur',
                maxLines: 1,
                style: TextStyle(
                  color: _kGreen,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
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
// 🎯 SHEET PRONOSTIC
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
        _TeamFlagCircle(team: team, size: 44),
        const SizedBox(height: 5),
        Text(
          team?.shortName ?? '—',
          style: const TextStyle(
            color: _kText,
            fontWeight: FontWeight.w800,
            fontSize: 11.5,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: value > 0 ? () => onChanged(value - 1) : null,
              icon: const Icon(Icons.remove_circle_outline_rounded, size: 22),
              color: _kGreen,
            ),
            Text(
              '$value',
              style: const TextStyle(
                color: _kText,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            IconButton(
              onPressed: value < 20 ? () => onChanged(value + 1) : null,
              icon: const Icon(Icons.add_circle_outline_rounded, size: 22),
              color: _kGreen,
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
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.emoji_events_rounded, color: _kGreen, size: 18),
                  SizedBox(width: 6),
                  Text(
                    'Mon pronostic',
                    style: TextStyle(
                      color: _kText,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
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
                      color: _kRed,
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
                    backgroundColor: _kGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _sending ? null : _submit,
                  child: _sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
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
                style: TextStyle(color: _kFaint, fontSize: 9.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧱 COMPOSANTS PARTAGÉS
// ═══════════════════════════════════════════════════════════════════════════

class _AboutStat extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  const _AboutStat({
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.22)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              label,
              style: const TextStyle(color: _kMuted, fontSize: 9.5),
            ),
          ],
        ),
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
