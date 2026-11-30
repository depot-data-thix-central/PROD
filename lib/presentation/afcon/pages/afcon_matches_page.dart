// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/afcon_matches_page.dart
// ⚽ HUB « MATCHS & CALENDRIER » — design clair officiel (verre dépoli, 3 pays)
// ─ Hero banner auto-scroll (photos admin) + compte à rebours
// ─ Rubriques : Matchs · Calendrier · Groupes · Tableau · Buteurs · Stats
// ─ 5 langues (EN FR SW PT AR) · AfconSearchSheet conservé (const)
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../core/afcon_hero_settings.dart';
import '../models/afcon_bracket_model.dart';
import '../models/afcon_models.dart';
import '../providers/afcon_favorites_provider.dart';
import '../providers/afcon_hub_provider.dart';
import '../providers/afcon_match_provider.dart';
import '../services/afcon_notification_service.dart';
import '../services/afcon_timezone_service.dart';
import '../widgets/afcon_hero_admin_sheet.dart';
import '../widgets/afcon_ui_kit.dart';

const _green = AfcColors.green;
const _text = AfcColors.text;
const _muted = AfcColors.muted;
const _faint = AfcColors.faint;
const _line = AfcColors.line;
const _red = AfcColors.red;
const _yellow = AfcColors.yellow;

enum _Rubrique { matchs, calendrier, groupes, tableau, buteurs, stats }

// ═══════════════════════════════════════════════════════════════════════════
// 🌍 TRADUCTIONS
// ═══════════════════════════════════════════════════════════════════════════

const AfcStrings _kS = {
  'en': {
    'afcon_title': 'AFCON 2027', 'm_title': 'Matches & Schedule', 'official_caf': 'OFFICIAL · CAF', 'edit_hero': 'Edit hero banner photos (admin)',
    'tip_search': 'Search', 'tip_share': 'Share', 'share_text': 'AFCON 2027 — Matches & Schedule', 'dates_tbc': 'Dates to be confirmed',
    'r_matches': 'Matches', 'r_calendar': 'Full Schedule', 'r_groups': 'Groups & Tables', 'r_bracket': 'Final Bracket', 'r_scorers': 'Top Scorers', 'r_stats': 'Statistics',
    'next_matches': 'Upcoming Matches', 'today': 'Today', 'none': 'No match scheduled for now.', 'see_detail': 'View details',
    'seg_all': 'All', 'seg_groups': 'Group stage', 'seg_final': 'Knockouts', 'matches_of': 'Matches on {date}', 'no_match_day': 'No match on this day.',
    'see_all_cal': 'View full schedule', 'reduce_cal': 'Collapse schedule',
    'group_n': 'Group {n}', 'expand': 'See more', 'collapse': 'Collapse', 'team': 'Team', 'c_pl': 'P', 'c_w': 'W', 'c_d': 'D', 'c_l': 'L', 'c_pts': 'Pts',
    'top_scorers': 'Top Scorers', 'no_goals': 'No goals yet.', 'goals_n': '⚽ {n} goals', 'path': 'Path:', 'all_teams': 'All teams', 'final_label': '🏆 FINAL', 'date_tbc': 'Date to be confirmed',
    'no_scorers': 'No goals scored yet.', 'scorers_rank': 'Scorers ranking', 'assists_n': '{n} A',
    'st_played': 'Matches played', 'st_goals': 'Goals scored', 'st_avg': 'Goals / match', 'st_clean': 'Clean sheets', 'st_pens': 'Penalty shootouts', 'st_reds': 'Red cards',
    'summary_title': 'Tournament summary', 'summary_empty': 'The tournament has not started yet. Statistics will fill in automatically from the first kick-off.',
    'summary_full': '{played} matches played out of {total} scheduled, {goals} goals scored (average {avg} per match), {clean} clean sheets and {reds} sendings-off. {pens}',
    'pens_n': '{n} matches were decided on penalties.',
    'other_services': 'Other Services', 'o_stadiums': 'Stadiums', 'o_teams': 'Teams', 'o_bracket': 'Bracket', 'o_scorers': 'Scorers',
    'search_hint': 'Team, match, stadium, city…', 'search_empty': 'Type to search teams, matches and host stadiums.', 'sec_teams': 'Teams', 'sec_matches': 'Matches', 'sec_stadiums': 'Stadiums', 'no_results': 'No results.',
  },
  'fr': {
    'afcon_title': 'CAN 2027', 'm_title': 'Matchs & Calendrier', 'official_caf': 'OFFICIEL · CAF', 'edit_hero': 'Modifier les photos du hero banner (admin)',
    'tip_search': 'Rechercher', 'tip_share': 'Partager', 'share_text': 'CAN 2027 — Matchs & Calendrier', 'dates_tbc': 'Dates à confirmer',
    'r_matches': 'Matchs', 'r_calendar': 'Calendrier Complet', 'r_groups': 'Groupes & Classements', 'r_bracket': 'Tableau Final', 'r_scorers': 'Buteurs', 'r_stats': 'Statistiques',
    'next_matches': 'Prochains Matchs', 'today': "Aujourd'hui", 'none': 'Aucun match programmé pour le moment.', 'see_detail': 'Voir le détail',
    'seg_all': 'Tous', 'seg_groups': 'Phase de groupes', 'seg_final': 'Phase finale', 'matches_of': 'Matchs du {date}', 'no_match_day': 'Aucun match ce jour.',
    'see_all_cal': 'Voir tout le calendrier', 'reduce_cal': 'Réduire le calendrier',
    'group_n': 'Groupe {n}', 'expand': 'Voir plus', 'collapse': 'Réduire', 'team': 'Équipe', 'c_pl': 'MJ', 'c_w': 'V', 'c_d': 'N', 'c_l': 'D', 'c_pts': 'Pts',
    'top_scorers': 'Meilleurs Buteurs', 'no_goals': 'Aucun but pour le moment.', 'goals_n': '⚽ {n} buts', 'path': 'Parcours :', 'all_teams': 'Toutes les équipes', 'final_label': '🏆 FINALE', 'date_tbc': 'Date à confirmer',
    'no_scorers': 'Aucun but marqué pour le moment.', 'scorers_rank': 'Classement des buteurs', 'assists_n': '{n} PD',
    'st_played': 'Matchs joués', 'st_goals': 'Buts marqués', 'st_avg': 'Buts / match', 'st_clean': 'Clean sheets', 'st_pens': 'Tirs au but', 'st_reds': 'Cartons rouges',
    'summary_title': 'Résumé du tournoi', 'summary_empty': "Le tournoi n'a pas encore débuté. Les statistiques s'alimenteront automatiquement dès les premiers coups d'envoi.",
    'summary_full': '{played} matchs joués sur {total} programmés, {goals} buts inscrits (moyenne {avg} par match), {clean} clean sheets et {reds} expulsions. {pens}',
    'pens_n': '{n} matchs se sont décidés aux tirs au but.',
    'other_services': 'Autres Services', 'o_stadiums': 'Stades', 'o_teams': 'Équipes', 'o_bracket': 'Tableau', 'o_scorers': 'Buteurs',
    'search_hint': 'Équipe, match, stade, ville…', 'search_empty': 'Tapez pour rechercher parmi les équipes, matchs et stades hôtes.', 'sec_teams': 'Équipes', 'sec_matches': 'Matchs', 'sec_stadiums': 'Stades', 'no_results': 'Aucun résultat.',
  },
  'sw': {
    'afcon_title': 'AFCON 2027', 'm_title': 'Mechi & Ratiba', 'official_caf': 'RASMI · CAF', 'edit_hero': 'Hariri picha za bango kuu (msimamizi)',
    'tip_search': 'Tafuta', 'tip_share': 'Shiriki', 'share_text': 'AFCON 2027 — Mechi & Ratiba', 'dates_tbc': 'Tarehe zitathibitishwa',
    'r_matches': 'Mechi', 'r_calendar': 'Ratiba Kamili', 'r_groups': 'Makundi & Msimamo', 'r_bracket': 'Hatua za Mwisho', 'r_scorers': 'Wafungaji', 'r_stats': 'Takwimu',
    'next_matches': 'Mechi Zijazo', 'today': 'Leo', 'none': 'Hakuna mechi iliyopangwa kwa sasa.', 'see_detail': 'Tazama maelezo',
    'seg_all': 'Zote', 'seg_groups': 'Hatua ya makundi', 'seg_final': 'Hatua ya mtoano', 'matches_of': 'Mechi za {date}', 'no_match_day': 'Hakuna mechi siku hii.',
    'see_all_cal': 'Tazama ratiba kamili', 'reduce_cal': 'Punguza ratiba',
    'group_n': 'Kundi {n}', 'expand': 'Zaidi', 'collapse': 'Punguza', 'team': 'Timu', 'c_pl': 'M', 'c_w': 'U', 'c_d': 'S', 'c_l': 'K', 'c_pts': 'Pt',
    'top_scorers': 'Wafungaji Bora', 'no_goals': 'Hakuna bao bado.', 'goals_n': '⚽ mabao {n}', 'path': 'Safari:', 'all_teams': 'Timu zote', 'final_label': '🏆 FAINALI', 'date_tbc': 'Tarehe itathibitishwa',
    'no_scorers': 'Hakuna bao lililofungwa bado.', 'scorers_rank': 'Orodha ya wafungaji', 'assists_n': 'pasi {n}',
    'st_played': 'Mechi zilizochezwa', 'st_goals': 'Mabao', 'st_avg': 'Mabao / mechi', 'st_clean': 'Bila kufungwa', 'st_pens': 'Mikwaju ya penalti', 'st_reds': 'Kadi nyekundu',
    'summary_title': 'Muhtasari wa mashindano', 'summary_empty': 'Mashindano bado hayajaanza. Takwimu zitajazwa kiotomatiki tangu mechi ya kwanza.',
    'summary_full': 'Mechi {played} kati ya {total} zimechezwa, mabao {goals} (wastani {avg} kwa mechi), mechi {clean} bila kufungwa na kadi nyekundu {reds}. {pens}',
    'pens_n': 'Mechi {n} ziliamuliwa kwa mikwaju ya penalti.',
    'other_services': 'Huduma Nyingine', 'o_stadiums': 'Viwanja', 'o_teams': 'Timu', 'o_bracket': 'Mtoano', 'o_scorers': 'Wafungaji',
    'search_hint': 'Timu, mechi, uwanja, mji…', 'search_empty': 'Andika kutafuta timu, mechi na viwanja vya wenyeji.', 'sec_teams': 'Timu', 'sec_matches': 'Mechi', 'sec_stadiums': 'Viwanja', 'no_results': 'Hakuna matokeo.',
  },
  'pt': {
    'afcon_title': 'CAN 2027', 'm_title': 'Jogos & Calendário', 'official_caf': 'OFICIAL · CAF', 'edit_hero': 'Editar as fotos do banner (admin)',
    'tip_search': 'Pesquisar', 'tip_share': 'Partilhar', 'share_text': 'CAN 2027 — Jogos & Calendário', 'dates_tbc': 'Datas por confirmar',
    'r_matches': 'Jogos', 'r_calendar': 'Calendário Completo', 'r_groups': 'Grupos & Classificação', 'r_bracket': 'Quadro Final', 'r_scorers': 'Marcadores', 'r_stats': 'Estatísticas',
    'next_matches': 'Próximos Jogos', 'today': 'Hoje', 'none': 'Nenhum jogo agendado de momento.', 'see_detail': 'Ver detalhe',
    'seg_all': 'Todos', 'seg_groups': 'Fase de grupos', 'seg_final': 'Fase final', 'matches_of': 'Jogos de {date}', 'no_match_day': 'Sem jogos neste dia.',
    'see_all_cal': 'Ver todo o calendário', 'reduce_cal': 'Reduzir o calendário',
    'group_n': 'Grupo {n}', 'expand': 'Ver mais', 'collapse': 'Reduzir', 'team': 'Equipa', 'c_pl': 'J', 'c_w': 'V', 'c_d': 'E', 'c_l': 'D', 'c_pts': 'Pts',
    'top_scorers': 'Melhores Marcadores', 'no_goals': 'Ainda sem golos.', 'goals_n': '⚽ {n} golos', 'path': 'Percurso:', 'all_teams': 'Todas as equipas', 'final_label': '🏆 FINAL', 'date_tbc': 'Data por confirmar',
    'no_scorers': 'Ainda sem golos marcados.', 'scorers_rank': 'Classificação de marcadores', 'assists_n': '{n} A',
    'st_played': 'Jogos disputados', 'st_goals': 'Golos marcados', 'st_avg': 'Golos / jogo', 'st_clean': 'Jogos sem sofrer', 'st_pens': 'Desempates por penáltis', 'st_reds': 'Cartões vermelhos',
    'summary_title': 'Resumo do torneio', 'summary_empty': 'O torneio ainda não começou. As estatísticas serão preenchidas automaticamente desde o primeiro apito.',
    'summary_full': '{played} jogos disputados de {total} agendados, {goals} golos (média {avg} por jogo), {clean} jogos sem sofrer golos e {reds} expulsões. {pens}',
    'pens_n': '{n} jogos decididos nos penáltis.',
    'other_services': 'Outros Serviços', 'o_stadiums': 'Estádios', 'o_teams': 'Equipas', 'o_bracket': 'Quadro', 'o_scorers': 'Marcadores',
    'search_hint': 'Equipa, jogo, estádio, cidade…', 'search_empty': 'Escreva para pesquisar equipas, jogos e estádios anfitriões.', 'sec_teams': 'Equipas', 'sec_matches': 'Jogos', 'sec_stadiums': 'Estádios', 'no_results': 'Sem resultados.',
  },
  'ar': {
    'afcon_title': 'كأس إفريقيا 2027', 'm_title': 'المباريات والجدول', 'official_caf': 'رسمي · CAF', 'edit_hero': 'تعديل صور البانر (مسؤول)',
    'tip_search': 'بحث', 'tip_share': 'مشاركة', 'share_text': 'كأس إفريقيا 2027 — المباريات والجدول', 'dates_tbc': 'المواعيد سيُعلن عنها',
    'r_matches': 'المباريات', 'r_calendar': 'الجدول الكامل', 'r_groups': 'المجموعات والترتيب', 'r_bracket': 'الأدوار النهائية', 'r_scorers': 'الهدافون', 'r_stats': 'الإحصائيات',
    'next_matches': 'المباريات القادمة', 'today': 'اليوم', 'none': 'لا توجد مباريات مبرمجة حاليًا.', 'see_detail': 'عرض التفاصيل',
    'seg_all': 'الكل', 'seg_groups': 'دور المجموعات', 'seg_final': 'الأدوار الإقصائية', 'matches_of': 'مباريات {date}', 'no_match_day': 'لا توجد مباريات في هذا اليوم.',
    'see_all_cal': 'عرض الجدول الكامل', 'reduce_cal': 'طيّ الجدول',
    'group_n': 'المجموعة {n}', 'expand': 'المزيد', 'collapse': 'طيّ', 'team': 'الفريق', 'c_pl': 'لعب', 'c_w': 'ف', 'c_d': 'ت', 'c_l': 'خ', 'c_pts': 'نقاط',
    'top_scorers': 'أفضل الهدافين', 'no_goals': 'لا توجد أهداف بعد.', 'goals_n': '⚽ {n} أهداف', 'path': 'المسار:', 'all_teams': 'كل الفرق', 'final_label': '🏆 النهائي', 'date_tbc': 'الموعد سيُعلن لاحقًا',
    'no_scorers': 'لم تُسجَّل أهداف بعد.', 'scorers_rank': 'ترتيب الهدافين', 'assists_n': '{n} تمريرة',
    'st_played': 'مباريات لُعبت', 'st_goals': 'أهداف مسجلة', 'st_avg': 'أهداف / مباراة', 'st_clean': 'شباك نظيفة', 'st_pens': 'ركلات الترجيح', 'st_reds': 'بطاقات حمراء',
    'summary_title': 'ملخص البطولة', 'summary_empty': 'لم تبدأ البطولة بعد. ستُملأ الإحصائيات تلقائيًا منذ أول صافرة.',
    'summary_full': 'لُعبت {played} مباراة من أصل {total}، وسُجّل {goals} هدفًا (بمعدل {avg} للمباراة)، {clean} شباك نظيفة و{reds} حالات طرد. {pens}',
    'pens_n': 'حُسمت {n} مباريات بركلات الترجيح.',
    'other_services': 'خدمات أخرى', 'o_stadiums': 'الملاعب', 'o_teams': 'الفرق', 'o_bracket': 'الجدول', 'o_scorers': 'الهدافون',
    'search_hint': 'فريق، مباراة، ملعب، مدينة…', 'search_empty': 'اكتب للبحث في الفرق والمباريات والملاعب المضيفة.', 'sec_teams': 'الفرق', 'sec_matches': 'المباريات', 'sec_stadiums': 'الملاعب', 'no_results': 'لا توجد نتائج.',
  },
};

extension _MatchStr on AfcLang {
  String m(String key, {Map<String, String> a = const {}}) => tr(_kS, key, args: a);
}

// ═══════════════════════════════════════════════════════════════════════════
// 📄 PAGE
// ═══════════════════════════════════════════════════════════════════════════

class AfconMatchesPage extends ConsumerStatefulWidget {
  const AfconMatchesPage({super.key});

  @override
  ConsumerState<AfconMatchesPage> createState() => _AfconMatchesPageState();
}

class _AfconMatchesPageState extends ConsumerState<AfconMatchesPage> with WidgetsBindingObserver {
  _Rubrique _rubrique = _Rubrique.matchs;
  int _phase = 0; // 0 tous · 1 groupes · 2 phase finale
  DateTime _selectedDay = AfconTimezoneService.dayKey(DateTime.now(), AfconClockMode.eat);
  bool _showAllDays = false;
  final Set<GroupLetter> _expandedGroups = {};
  String? _parcoursTeam;
  final AfconHeroController _hero = AfconHeroController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(AfconTimezoneService.ensureInitialized());
    unawaited(_hero.loadSettings());
    unawaited(_hero.refreshAdmin());
    Future.microtask(() {
      ref.read(afconNotifierProvider.notifier).ensureLoaded();
      ref.read(afconNotificationBridgeProvider);
      unawaited(ref.read(afconNotificationServiceProvider).init());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final notifier = ref.read(afconNotifierProvider.notifier);
    if (state == AppLifecycleState.paused) {
      notifier.stopLiveRefresh();
    } else if (state == AppLifecycleState.resumed) {
      notifier.resumeLiveRefresh();
      notifier.refreshMatches();
      unawaited(ref.read(afconNotificationServiceProvider).resync());
      unawaited(_hero.refreshAdmin());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hero.dispose();
    super.dispose();
  }

  void _openMatch(String id) {
    HapticFeedback.lightImpact();
    context.pushNamed('afconMatch', pathParameters: {'matchId': id});
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final state = ref.watch(afconNotifierProvider);
    final hub = ref.watch(afconHubProvider);

    return Directionality(
      textDirection: l.dir,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            const Positioned.fill(child: AfcPageBackground()),
            RefreshIndicator(
              color: _green,
              onRefresh: () => ref.read(afconNotifierProvider.notifier).refreshMatches(),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverAppBar(
                    pinned: true,
                    elevation: 0,
                    scrolledUnderElevation: 0,
                    toolbarHeight: 60,
                    backgroundColor: Colors.transparent,
                    surfaceTintColor: Colors.transparent,
                    iconTheme: const IconThemeData(color: _text),
                    flexibleSpace: afcGlassFlex(),
                    title: afcBarTitle(l.m('m_title'), l.hostsLine),
                    actions: [
                      IconButton(
                        tooltip: l.m('tip_search'),
                        icon: const Icon(Icons.search_rounded, color: _text),
                        onPressed: () => showModalBottomSheet<void>(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => const AfconSearchSheet()),
                      ),
                      IconButton(
                        tooltip: l.m('tip_share'),
                        icon: const Icon(Icons.ios_share_rounded, color: _text),
                        onPressed: () => Share.share('${l.m('share_text')}\n${l.hostsLine}\nhttps://depot-data-thix-central.github.io/PROD/afcon'),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AnimatedBuilder(
                            animation: _hero,
                            builder: (_, __) => AfcHeroBanner(
                              hero: _hero,
                              title: l.m('afcon_title'),
                              subtitle: l.m('m_title'),
                              defaultSubtitles: l.hosts,
                              badge: l.m('official_caf'),
                              editLabel: l.m('edit_hero'),
                              onEdit: () => AfconHeroAdminSheet.show(context, _hero),
                              height: 170,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _CountdownStrip(hub: hub, l: l),
                          const SizedBox(height: 14),
                          _RubriqueGrid(l: l, liveCount: hub.liveCount, selected: _rubrique, onSelect: (r) => setState(() => _rubrique = r)),
                          const SizedBox(height: 18),
                          switch (_rubrique) {
                            _Rubrique.matchs => _MatchsSection(l: l, hub: hub, state: state, onOpen: _openMatch),
                            _Rubrique.calendrier => _CalendrierSection(
                                l: l,
                                state: state,
                                phase: _phase,
                                onPhase: (i) => setState(() => _phase = i),
                                selectedDay: _selectedDay,
                                onSelectDay: (d) => setState(() => _selectedDay = d),
                                showAll: _showAllDays,
                                onToggleAll: () => setState(() => _showAllDays = !_showAllDays),
                                onOpen: _openMatch,
                              ),
                            _Rubrique.groupes => _GroupesSection(
                                l: l,
                                expanded: _expandedGroups,
                                onToggle: (g) => setState(() {
                                  if (!_expandedGroups.remove(g)) _expandedGroups.add(g);
                                }),
                                scorers: hub.scorers,
                                state: state,
                              ),
                            _Rubrique.tableau => _TableauSection(l: l, state: state, parcours: _parcoursTeam, onParcours: (id) => setState(() => _parcoursTeam = id), onOpen: _openMatch),
                            _Rubrique.buteurs => _ButeursSection(l: l, hub: hub, state: state),
                            _Rubrique.stats => _StatsSection(l: l, state: state),
                          },
                          const SizedBox(height: 22),
                          _OtherServices(
                            l: l,
                            onStades: () => context.pushNamed('afconStadiums'),
                            onEquipes: () => context.pushNamed('afconTeams'),
                            onTableau: () => setState(() => _rubrique = _Rubrique.tableau),
                            onButeurs: () => setState(() => _rubrique = _Rubrique.buteurs),
                          ),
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
}

// ═══════════════════════════════════════════════════════════════════════════
// ⏱️ COMPTE À REBOURS
// ═══════════════════════════════════════════════════════════════════════════

class _CountdownStrip extends ConsumerWidget {
  final AfconHubSnapshot hub;
  final AfcLang l;
  const _CountdownStrip({required this.hub, required this.l});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(afconNowProvider);
    final opening = hub.openingMatch;
    final last = hub.upcomingMatches.isEmpty ? opening : hub.upcomingMatches.last;
    final countdown = opening == null ? 'J−—' : AfconTimezoneService.countdown(opening.scheduledAt, now);
    final range = opening == null ? l.m('dates_tbc') : '${l.date('dd MMM', opening.scheduledAt)} – ${l.date('dd MMM yyyy', (last ?? opening).scheduledAt)}';

    return AfcGlass(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: _yellow, borderRadius: BorderRadius.circular(20)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.timer_outlined, size: 15, color: AfcColors.greenDeep),
                const SizedBox(width: 5),
                Text(countdown, style: const TextStyle(color: AfcColors.greenDeep, fontWeight: FontWeight.w900, fontSize: 14)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(range, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w600)),
                Text(l.hostsLine, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _text, fontSize: 12, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          if (hub.hasLive)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(color: _red, borderRadius: BorderRadius.circular(14)),
              child: Text('${hub.liveCount} LIVE', style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w900)),
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧩 RUBRIQUES — petits cercles aux couleurs de l'événement
// ═══════════════════════════════════════════════════════════════════════════

class _RubriqueGrid extends StatelessWidget {
  final AfcLang l;
  final int liveCount;
  final _Rubrique selected;
  final ValueChanged<_Rubrique> onSelect;
  const _RubriqueGrid({required this.l, required this.liveCount, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    AfcDot dot(_Rubrique r, IconData icon, String label, Color color, {int badge = 0}) {
      return AfcDot(icon: icon, label: label, color: color, badge: badge, selected: selected == r, onTap: () => onSelect(r));
    }

    return AfcGlass(
      radius: 24,
      padding: const EdgeInsets.fromLTRB(8, 14, 8, 10),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        childAspectRatio: 1.15,
        children: [
          dot(_Rubrique.matchs, Icons.sports_soccer_rounded, l.m('r_matches'), _green, badge: liveCount),
          dot(_Rubrique.calendrier, Icons.calendar_month_rounded, l.m('r_calendar'), AfcColors.cyan),
          dot(_Rubrique.groupes, Icons.table_chart_rounded, l.m('r_groups'), AfcColors.orange),
          dot(_Rubrique.tableau, Icons.account_tree_rounded, l.m('r_bracket'), AfcColors.lime),
          dot(_Rubrique.buteurs, Icons.sports_rounded, l.m('r_scorers'), _red),
          dot(_Rubrique.stats, Icons.insights_rounded, l.m('r_stats'), AfcColors.greenDeep),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚽ RUBRIQUE MATCHS
// ═══════════════════════════════════════════════════════════════════════════

class _MatchsSection extends StatelessWidget {
  final AfcLang l;
  final AfconHubSnapshot hub;
  final AfconState state;
  final void Function(String) onOpen;
  const _MatchsSection({required this.l, required this.hub, required this.state, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final list = [...hub.liveMatches, ...hub.upcomingMatches.take(4)];
    return AfcGlass(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          AfcCardHeader(title: l.m('next_matches'), actionLabel: l.m('today')),
          if (list.isEmpty)
            Padding(padding: const EdgeInsets.all(24), child: Text(l.m('none'), textAlign: TextAlign.center, style: const TextStyle(color: _muted, fontSize: 12)))
          else
            for (final m in list) _MatchRow(match: m, state: state, onOpen: onOpen),
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: _green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                onPressed: list.isEmpty ? null : () => onOpen(list.first.id),
                icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                label: Text(l.m('see_detail'), style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MatchRow extends StatelessWidget {
  final AfconMatch match;
  final AfconState state;
  final void Function(String) onOpen;
  const _MatchRow({required this.match, required this.state, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final home = state.teamById(match.homeTeamId);
    final away = state.teamById(match.awayTeamId);
    final stadium = state.stadiumById(match.stadiumId);
    final live = match.status.isLive;
    final finished = match.status.isCompleted;
    final center = finished || live ? match.displayScore : AfconTimezoneService.hourLabel(match.scheduledAt, const AfconTimezonePrefs()).split(' · ').first;

    return InkWell(
      onTap: () => onOpen(match.id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: _line))),
        child: Row(
          children: [
            Text(home?.country.flagEmoji ?? '🏳️', style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (live)
                        Container(
                          margin: const EdgeInsetsDirectional.only(end: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: _red, borderRadius: BorderRadius.circular(10)),
                          child: const Text('LIVE', style: TextStyle(fontSize: 8, color: Colors.white, fontWeight: FontWeight.w900)),
                        ),
                      Text(center, style: TextStyle(color: live ? _red : _text, fontSize: 15, fontWeight: FontWeight.w900)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(stadium == null ? '${home?.shortName ?? '?'} · ${away?.shortName ?? '?'}' : '${stadium.name}, ${stadium.city}', textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _faint, fontSize: 10)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(away?.country.flagEmoji ?? '🏳️', style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right_rounded, color: _green, size: 20),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📅 RUBRIQUE CALENDRIER
// ═══════════════════════════════════════════════════════════════════════════

class _CalendrierSection extends ConsumerWidget {
  final AfcLang l;
  final AfconState state;
  final int phase;
  final ValueChanged<int> onPhase;
  final DateTime selectedDay;
  final ValueChanged<DateTime> onSelectDay;
  final bool showAll;
  final VoidCallback onToggleAll;
  final void Function(String) onOpen;
  const _CalendrierSection({required this.l, required this.state, required this.phase, required this.onPhase, required this.selectedDay, required this.onSelectDay, required this.showAll, required this.onToggleAll, required this.onOpen});

  List<AfconMatch> _filtered() {
    return state.matches.where((m) {
      if (phase == 1) return m.stage == CompetitionStage.groupStage;
      if (phase == 2) return m.stage != CompetitionStage.groupStage;
      return true;
    }).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(afconTimezoneProvider).mode;
    final matches = _filtered();
    final days = <DateTime>{for (final m in matches) AfconTimezoneService.dayKey(m.scheduledAt, mode)}.toList()..sort();
    final dayMatches = matches.where((m) => AfconTimezoneService.dayKey(m.scheduledAt, mode) == selectedDay).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AfcSegmented(labels: [l.m('seg_all'), l.m('seg_groups'), l.m('seg_final')], index: phase, onChanged: onPhase),
        const SizedBox(height: 12),
        SizedBox(
          height: 68,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: days.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final d = days[i];
              final sel = d == selectedDay;
              return InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => onSelectDay(d),
                child: Container(
                  width: 62,
                  decoration: BoxDecoration(color: sel ? _green : Colors.white.withOpacity(0.85), borderRadius: BorderRadius.circular(18), border: Border.all(color: sel ? _green : _line)),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(l.date('EEE', d), style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: sel ? Colors.white70 : _faint)),
                      Text(l.date('dd', d), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: sel ? Colors.white : _text)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        AfcGlass(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              AfcCardHeader(title: l.m('matches_of', a: {'date': l.date('dd MMMM yyyy', selectedDay)})),
              if (dayMatches.isEmpty)
                Padding(padding: const EdgeInsets.all(20), child: Text(l.m('no_match_day'), style: const TextStyle(color: _muted, fontSize: 12)))
              else
                for (final m in dayMatches) _MatchRow(match: m, state: state, onOpen: onOpen),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: _green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          onPressed: onToggleAll,
          icon: Icon(showAll ? Icons.expand_less_rounded : Icons.calendar_month_rounded, size: 16),
          label: Text(showAll ? l.m('reduce_cal') : l.m('see_all_cal'), style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
        if (showAll) ...[
          const SizedBox(height: 14),
          for (final d in days)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AfcGlass(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    AfcCardHeader(title: l.date('EEEE dd MMMM', d)),
                    for (final m in matches.where((m) => AfconTimezoneService.dayKey(m.scheduledAt, mode) == d)) _MatchRow(match: m, state: state, onOpen: onOpen),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📊 RUBRIQUE GROUPES & CLASSEMENTS
// ═══════════════════════════════════════════════════════════════════════════

class _GroupesSection extends ConsumerWidget {
  final AfcLang l;
  final Set<GroupLetter> expanded;
  final ValueChanged<GroupLetter> onToggle;
  final List<AfconScorerRow> scorers;
  final AfconState state;
  const _GroupesSection({required this.l, required this.expanded, required this.onToggle, required this.scorers, required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qual = ref.watch(afconQualificationProvider);
    final letters = qual.standings.keys.toList()..sort((a, b) => a.index.compareTo(b.index));
    final bestThirdIds = qual.bestThirds.map((r) => r.team.id).toSet();
    final heads = [l.m('c_pl'), l.m('c_w'), l.m('c_d'), l.m('c_l'), l.m('c_pts')];

    return Column(
      children: [
        for (final letter in letters) ...[
          AfcGlass(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                AfcCardHeader(title: l.m('group_n', a: {'n': letter.name.toUpperCase()}), actionLabel: expanded.contains(letter) ? l.m('collapse') : l.m('expand'), onAction: () => onToggle(letter)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  child: Row(
                    children: [
                      const SizedBox(width: 22, child: Text('#', style: TextStyle(color: _faint, fontSize: 10))),
                      Expanded(child: Text(l.m('team'), style: const TextStyle(color: _faint, fontSize: 10))),
                      for (final h in heads) SizedBox(width: 30, child: Text(h, textAlign: TextAlign.center, style: const TextStyle(color: _faint, fontSize: 10))),
                    ],
                  ),
                ),
                for (var i = 0; i < (expanded.contains(letter) ? qual.standings[letter]!.length : 2); i++)
                  _StandingLine(row: qual.standings[letter]![i], rank: i + 1, leader: i == 0, bestThird: i == 2 && bestThirdIds.contains(qual.standings[letter]![i].team.id)),
                const SizedBox(height: 8),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        AfcGlass(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              AfcCardHeader(title: l.m('top_scorers')),
              if (scorers.isEmpty)
                Padding(padding: const EdgeInsets.all(16), child: Text(l.m('no_goals'), style: const TextStyle(color: _muted, fontSize: 12)))
              else
                for (var i = 0; i < scorers.take(3).length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        Text(i == 0 ? '🥇' : (i == 1 ? '🥈' : '🥉'), style: const TextStyle(fontSize: 20)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(scorers[i].name, style: const TextStyle(color: _text, fontSize: 13, fontWeight: FontWeight.w800)),
                              Text(state.teamById(scorers[i].teamId)?.name ?? '—', style: const TextStyle(color: _faint, fontSize: 10)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: _green.withOpacity(0.10), borderRadius: BorderRadius.circular(14)),
                          child: Text(l.m('goals_n', a: {'n': '${scorers[i].goals}'}), style: const TextStyle(color: _green, fontSize: 10, fontWeight: FontWeight.w900)),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StandingLine extends StatelessWidget {
  final AfconGroupStandingRow row;
  final int rank;
  final bool leader;
  final bool bestThird;
  const _StandingLine({required this.row, required this.rank, required this.leader, required this.bestThird});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: leader ? _yellow.withOpacity(0.16) : (bestThird ? AfcColors.cyan.withOpacity(0.08) : Colors.transparent),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          SizedBox(width: 22, child: Text('$rank', style: const TextStyle(color: _text, fontSize: 11))),
          Expanded(
            child: Row(
              children: [
                Text(row.team.country.flagEmoji, style: const TextStyle(fontSize: 15)),
                const SizedBox(width: 6),
                Flexible(child: Text(row.team.shortName, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _text, fontSize: 13, fontWeight: FontWeight.w800))),
              ],
            ),
          ),
          for (final v in [row.played, row.wins, row.draws, row.losses]) SizedBox(width: 30, child: Text('$v', textAlign: TextAlign.center, style: const TextStyle(color: _text, fontSize: 11))),
          SizedBox(width: 30, child: Text('${row.points}', textAlign: TextAlign.center, style: const TextStyle(color: _green, fontSize: 13, fontWeight: FontWeight.w900))),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏆 RUBRIQUE TABLEAU FINAL
// ═══════════════════════════════════════════════════════════════════════════

class _TableauSection extends ConsumerWidget {
  final AfcLang l;
  final AfconState state;
  final String? parcours;
  final ValueChanged<String?> onParcours;
  final void Function(String) onOpen;
  const _TableauSection({required this.l, required this.state, required this.parcours, required this.onParcours, required this.onOpen});

  static const double _colW = 150;
  static const double _colGap = 36;
  static const double _slotH = 78;
  static const double _nodeH = 64;
  static const double _headerH = 30;
  static const double _pad = 12;

  double _colX(int c) => _pad + c * (_colW + _colGap);
  double _nodeY(int c, int i) => _headerH + _pad + (i + 0.5) * (1 << c) * _slotH - _nodeH / 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bracket = ref.watch(afconBracketProvider);
    final teams = state.teamsById.values.toList()..sort((a, b) => a.name.compareTo(b.name));
    final canvasW = _pad * 2 + 4 * _colW + 3 * _colGap;
    final canvasH = _headerH + 8 * _slotH + _pad * 2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AfcGlass(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            children: [
              const Icon(Icons.filter_alt_outlined, color: _green, size: 18),
              const SizedBox(width: 8),
              Text(l.m('path'), style: const TextStyle(color: _text, fontSize: 12.5, fontWeight: FontWeight.w800)),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButton<String?>(
                  value: parcours,
                  isExpanded: true,
                  underline: const SizedBox.shrink(),
                  hint: Text(l.m('all_teams'), style: const TextStyle(color: _faint, fontSize: 12)),
                  items: [
                    DropdownMenuItem<String?>(value: null, child: Text(l.m('all_teams'))),
                    for (final t in teams) DropdownMenuItem<String?>(value: t.id, child: Text('${t.country.flagEmoji} ${t.shortName}')),
                  ],
                  onChanged: onParcours,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AfcGlass(
          padding: const EdgeInsets.all(8),
          child: SizedBox(
            height: 420,
            child: InteractiveViewer(
              constrained: false,
              boundaryMargin: const EdgeInsets.all(160),
              minScale: 0.4,
              maxScale: 2.2,
              child: SizedBox(
                width: canvasW,
                height: canvasH,
                child: Stack(
                  children: [
                    Positioned.fill(child: CustomPaint(painter: _Connectors(bracket: bracket, colX: _colX, nodeY: _nodeY, colW: _colW, nodeH: _nodeH, highlight: parcours))),
                    for (var c = 0; c < AfconKnockoutRound.values.length; c++)
                      Positioned(left: _colX(c), top: 6, width: _colW, child: Text(AfconKnockoutRound.values[c].label, textAlign: TextAlign.center, style: const TextStyle(color: _faint, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 0.5))),
                    for (var c = 0; c < AfconKnockoutRound.values.length; c++)
                      for (final node in bracket.nodesOf(AfconKnockoutRound.values[c]))
                        Positioned(
                          left: _colX(c),
                          top: _nodeY(c, node.index),
                          width: _colW,
                          height: _nodeH,
                          child: _BracketNode(
                            node: node,
                            isFinal: node.round == AfconKnockoutRound.finalMatch,
                            dimmed: parcours != null && !node.involves(parcours!),
                            highlighted: parcours != null && node.involves(parcours!),
                            onTap: () {
                              if (node.match != null) onOpen(node.match!.id);
                            },
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(color: _yellow, borderRadius: BorderRadius.circular(22)),
          child: Column(
            children: [
              Text(l.m('final_label'), style: const TextStyle(color: AfcColors.greenDeep, fontSize: 11, fontWeight: FontWeight.w900)),
              Text(bracket.finalMatch == null ? l.m('date_tbc') : AfconTimezoneService.kickoffLabel(bracket.finalMatch!.scheduledAt, const AfconTimezonePrefs()), textAlign: TextAlign.center, style: const TextStyle(color: AfcColors.greenDeep, fontSize: 13, fontWeight: FontWeight.w900)),
            ],
          ),
        ),
      ],
    );
  }
}

class _BracketNode extends StatelessWidget {
  final AfconBracketNode node;
  final bool isFinal;
  final bool dimmed;
  final bool highlighted;
  final VoidCallback onTap;
  const _BracketNode({required this.node, required this.isFinal, required this.dimmed, required this.highlighted, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final m = node.match;
    final winner = node.winnerId;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: dimmed ? 0.3 : 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: isFinal ? _yellow.withOpacity(0.18) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: highlighted ? _green : (isFinal ? AfcColors.orange : _line), width: highlighted || isFinal ? 1.6 : 1),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final side in [node.home, node.away])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Text(side.flag, style: const TextStyle(fontSize: 11)),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          side.displayLabel,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: winner != null && winner == side.teamId ? _green : (side.isReal ? _text : _faint), fontStyle: side.isPropagated ? FontStyle.italic : FontStyle.normal),
                        ),
                      ),
                      if (m != null) Text('${side == node.home ? m.homeScore ?? '-' : m.awayScore ?? '-'}', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: _text)),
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

class _Connectors extends CustomPainter {
  final AfconBracket bracket;
  final double Function(int) colX;
  final double Function(int, int) nodeY;
  final double colW;
  final double nodeH;
  final String? highlight;
  const _Connectors({required this.bracket, required this.colX, required this.nodeY, required this.colW, required this.nodeH, this.highlight});

  @override
  void paint(Canvas canvas, Size size) {
    for (var c = 1; c < AfconKnockoutRound.values.length; c++) {
      final prev = AfconKnockoutRound.values[c - 1];
      for (final node in bracket.nodesOf(AfconKnockoutRound.values[c])) {
        for (final fi in [node.feeders.home, node.feeders.away]) {
          if (fi == null) continue;
          final feeder = bracket.nodesOf(prev).where((n) => n.index == fi).firstOrNull;
          if (feeder == null) continue;
          final x1 = colX(c - 1) + colW;
          final y1 = nodeY(c - 1, fi) + nodeH / 2;
          final x2 = colX(c);
          final y2 = nodeY(c, node.index) + nodeH / 2;
          final midX = (x1 + x2) / 2;
          final hot = highlight != null && (node.involves(highlight!) || feeder.involves(highlight!));
          final paint = Paint()
            ..color = hot ? _green.withOpacity(0.85) : _green.withOpacity(0.18)
            ..strokeWidth = hot ? 1.8 : 1.1
            ..style = PaintingStyle.stroke;
          canvas.drawPath(Path()..moveTo(x1, y1)..lineTo(midX, y1)..lineTo(midX, y2)..lineTo(x2, y2), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Connectors old) => old.highlight != highlight || old.bracket.playedSlots != bracket.playedSlots;
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚽ RUBRIQUE BUTEURS
// ═══════════════════════════════════════════════════════════════════════════

class _ButeursSection extends StatelessWidget {
  final AfcLang l;
  final AfconHubSnapshot hub;
  final AfconState state;
  const _ButeursSection({required this.l, required this.hub, required this.state});

  @override
  Widget build(BuildContext context) {
    if (hub.scorers.isEmpty) {
      return AfcGlass(child: Text(l.m('no_scorers'), textAlign: TextAlign.center, style: const TextStyle(color: _muted, fontSize: 12.5)));
    }
    return AfcGlass(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          AfcCardHeader(title: l.m('scorers_rank')),
          for (var i = 0; i < hub.scorers.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(color: i == 0 ? _yellow.withOpacity(0.16) : Colors.transparent, border: const Border(top: BorderSide(color: _line))),
              child: Row(
                children: [
                  SizedBox(width: 30, child: Text(i == 0 ? '🥇' : (i == 1 ? '🥈' : (i == 2 ? '🥉' : '${i + 1}')), style: TextStyle(fontSize: i < 3 ? 18 : 12, color: _muted, fontWeight: FontWeight.w900))),
                  Text(state.teamById(hub.scorers[i].teamId)?.country.flagEmoji ?? '🏳️', style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(hub.scorers[i].name, style: const TextStyle(color: _text, fontSize: 13, fontWeight: FontWeight.w800)),
                        Text(state.teamById(hub.scorers[i].teamId)?.name ?? '—', style: const TextStyle(color: _faint, fontSize: 10)),
                      ],
                    ),
                  ),
                  if (hub.scorers[i].assists > 0)
                    Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: Text(l.m('assists_n', a: {'n': '${hub.scorers[i].assists}'}), style: const TextStyle(color: _green, fontSize: 10.5))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: _green.withOpacity(0.10), borderRadius: BorderRadius.circular(14)),
                    child: Text('⚽ ${hub.scorers[i].goals}', style: const TextStyle(color: _green, fontSize: 10.5, fontWeight: FontWeight.w900)),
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
// 📈 RUBRIQUE STATISTIQUES
// ═══════════════════════════════════════════════════════════════════════════

class _StatsSection extends StatelessWidget {
  final AfcLang l;
  final AfconState state;
  const _StatsSection({required this.l, required this.state});

  @override
  Widget build(BuildContext context) {
    final finished = state.matches.where((m) => m.status.isCompleted).toList();
    final total = state.matches.length;
    var goals = 0, cleanSheets = 0, tabs = 0, reds = 0;
    for (final m in finished) {
      final h = m.homeScore ?? 0, a = m.awayScore ?? 0;
      goals += h + a;
      if (h == 0 || a == 0) cleanSheets++;
      if (m.homePenaltyScore != null) tabs++;
    }
    for (final events in state.eventsByMatchId.values) {
      for (final e in events) {
        if (e.type == MatchEventType.redCard || e.type == MatchEventType.secondYellow) reds++;
      }
    }
    final avg = finished.isEmpty ? 0.0 : goals / finished.length;
    final denom = finished.isEmpty ? 1.0 : finished.length.toDouble().clamp(1, 999).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AfcGlass(
          child: Wrap(
            spacing: 14,
            runSpacing: 18,
            alignment: WrapAlignment.center,
            children: [
              AfcStatRing(value: finished.length.toDouble(), max: total.toDouble(), label: l.m('st_played')),
              AfcStatRing(value: goals.toDouble(), max: (finished.length * 4).toDouble().clamp(1, 999).toDouble(), label: l.m('st_goals'), color: AfcColors.orange),
              AfcStatRing(value: avg, max: 5, display: avg.toStringAsFixed(1), label: l.m('st_avg'), color: AfcColors.lime),
              AfcStatRing(value: cleanSheets.toDouble(), max: denom, label: l.m('st_clean'), color: AfcColors.cyan),
              AfcStatRing(value: tabs.toDouble(), max: denom, label: l.m('st_pens'), color: _yellow),
              AfcStatRing(value: reds.toDouble(), max: (finished.length * 2).toDouble().clamp(1, 999).toDouble(), label: l.m('st_reds'), color: _red),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AfcGlass(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.m('summary_title'), style: const TextStyle(color: _text, fontSize: 14, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              Text(
                finished.isEmpty
                    ? l.m('summary_empty')
                    : l.m('summary_full', a: {'played': '${finished.length}', 'total': '$total', 'goals': '$goals', 'avg': avg.toStringAsFixed(2), 'clean': '$cleanSheets', 'reds': '$reds', 'pens': tabs > 0 ? l.m('pens_n', a: {'n': '$tabs'}) : ''}),
                style: const TextStyle(color: _muted, fontSize: 12, height: 1.5),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧭 AUTRES SERVICES
// ═══════════════════════════════════════════════════════════════════════════

class _OtherServices extends StatelessWidget {
  final AfcLang l;
  final VoidCallback onStades;
  final VoidCallback onEquipes;
  final VoidCallback onTableau;
  final VoidCallback onButeurs;
  const _OtherServices({required this.l, required this.onStades, required this.onEquipes, required this.onTableau, required this.onButeurs});

  @override
  Widget build(BuildContext context) {
    return AfcGlass(
      radius: 24,
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: AfcSectionHeader(title: l.m('other_services'))),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            childAspectRatio: 0.95,
            children: [
              AfcDot(icon: Icons.stadium_rounded, label: l.m('o_stadiums'), color: _green, onTap: onStades),
              AfcDot(icon: Icons.flag_rounded, label: l.m('o_teams'), color: AfcColors.cyan, onTap: onEquipes),
              AfcDot(icon: Icons.account_tree_rounded, label: l.m('o_bracket'), color: AfcColors.lime, onTap: onTableau),
              AfcDot(icon: Icons.sports_rounded, label: l.m('o_scorers'), color: _red, onTap: onButeurs),
            ],
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔎 RECHERCHE GLOBALE (publique, const — réutilisée par afcon_home_page)
// ═══════════════════════════════════════════════════════════════════════════

class AfconSearchSheet extends ConsumerStatefulWidget {
  const AfconSearchSheet({super.key, this.initialQuery = ''});
  final String initialQuery;

  @override
  ConsumerState<AfconSearchSheet> createState() => _AfconSearchSheetState();
}

class _AfconSearchSheetState extends ConsumerState<AfconSearchSheet> {
  late final TextEditingController _controller = TextEditingController(text: widget.initialQuery);
  late String _query = widget.initialQuery.trim().toLowerCase();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final state = ref.watch(afconNotifierProvider);
    final q = _query;

    final teams = q.isEmpty ? <AfconTeam>[] : state.teamsById.values.where((t) => t.name.toLowerCase().contains(q) || t.shortName.toLowerCase().contains(q)).take(6).toList();
    final stadiums = q.isEmpty ? <AfconStadium>[] : state.stadiumsById.values.where((s) => s.name.toLowerCase().contains(q) || s.city.toLowerCase().contains(q)).take(4).toList();
    final matches = q.isEmpty
        ? <AfconMatch>[]
        : state.matches.where((m) {
            final h = state.teamById(m.homeTeamId);
            final a = state.teamById(m.awayTeamId);
            return [h?.name, h?.shortName, a?.name, a?.shortName].whereType<String>().any((n) => n.toLowerCase().contains(q));
          }).take(6).toList();

    Widget label(String t) => Padding(padding: const EdgeInsets.only(top: 6, bottom: 2), child: Text(t, style: const TextStyle(color: _faint, fontSize: 11, fontWeight: FontWeight.w800)));

    return AfcSheetShell(
      child: SafeArea(
        top: false,
        child: Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
          padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(context).viewInsets.bottom + 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AfcSheetHandle(),
              TextField(
                controller: _controller,
                autofocus: true,
                style: const TextStyle(color: _text),
                decoration: InputDecoration(
                  hintText: l.m('search_hint'),
                  hintStyle: const TextStyle(color: _faint, fontSize: 12.5),
                  prefixIcon: const Icon(Icons.search_rounded, color: _green),
                  filled: true,
                  fillColor: _green.withOpacity(0.06),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
                onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: q.isEmpty
                    ? Padding(padding: const EdgeInsets.all(24), child: Text(l.m('search_empty'), textAlign: TextAlign.center, style: const TextStyle(color: _muted, fontSize: 12.5)))
                    : ListView(
                        shrinkWrap: true,
                        children: [
                          if (teams.isNotEmpty) ...[
                            label(l.m('sec_teams')),
                            for (final t in teams)
                              ListTile(
                                dense: true,
                                leading: Text(t.country.flagEmoji, style: const TextStyle(fontSize: 20)),
                                title: Text(t.name, style: const TextStyle(color: _text, fontWeight: FontWeight.w800, fontSize: 13)),
                                onTap: () {
                                  Navigator.pop(context);
                                  context.pushNamed('afconTeam', pathParameters: {'teamId': t.id});
                                },
                              ),
                          ],
                          if (matches.isNotEmpty) ...[
                            label(l.m('sec_matches')),
                            for (final m in matches)
                              ListTile(
                                dense: true,
                                leading: const Icon(Icons.sports_soccer_rounded, color: _green, size: 20),
                                title: Text('${state.teamById(m.homeTeamId)?.shortName ?? '?'} vs ${state.teamById(m.awayTeamId)?.shortName ?? '?'}', style: const TextStyle(color: _text, fontWeight: FontWeight.w800, fontSize: 13)),
                                subtitle: Text(AfconTimezoneService.kickoffLabel(m.scheduledAt, const AfconTimezonePrefs()), style: const TextStyle(color: _faint, fontSize: 10.5)),
                                onTap: () {
                                  Navigator.pop(context);
                                  context.pushNamed('afconMatch', pathParameters: {'matchId': m.id});
                                },
                              ),
                          ],
                          if (stadiums.isNotEmpty) ...[
                            label(l.m('sec_stadiums')),
                            for (final s in stadiums)
                              ListTile(
                                dense: true,
                                leading: const Icon(Icons.stadium_rounded, color: AfcColors.orange, size: 20),
                                title: Text(s.name, style: const TextStyle(color: _text, fontWeight: FontWeight.w800, fontSize: 13)),
                                subtitle: Text(s.city, style: const TextStyle(color: _faint, fontSize: 10.5)),
                                onTap: () {
                                  Navigator.pop(context);
                                  context.pushNamed('afconStadiums');
                                },
                              ),
                          ],
                          if (teams.isEmpty && matches.isEmpty && stadiums.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text(l.m('no_results'), textAlign: TextAlign.center, style: const TextStyle(color: _muted, fontSize: 12.5))),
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
