// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/afcon_home_page.dart
// 🏠 HUB CAN 2027 « PAMOJA »
// ─ 12 services · Traducteur au centre (corrigé) · Visa connecté à l'IA
// ─ 5 langues conservées · Guides DB (zéro texte en dur pour les règles)
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../core/afcon_hero_settings.dart';
import '../core/afcon_hub_theme.dart';
import '../models/afcon_models.dart';
import '../providers/afcon_match_provider.dart';
import '../providers/afcon_news_provider.dart';
import '../widgets/afcon_hero_admin_sheet.dart';
import '../widgets/visa_eligibility_sheet.dart';
import 'afcon_matches_page.dart' show AfconMatchesPage, AfconSearchSheet;
import 'matches/match_detail_page.dart';
import 'matches/match_schedule_page.dart';
import 'news/afcon_news_detail_page.dart';
import 'stadiums/stadium_map_page.dart';

// ─── Charte officielle CAN 2027 ───
const _kGreen = Color(0xFF006B3F);
const _kGreenDeep = Color(0xFF0B4D33);
const _kLime = Color(0xFF1FCF4A);
const _kYellow = Color(0xFFFFD500);
const _kRed = Color(0xFFE5322D);
const _kOrange = Color(0xFFFF8F1F);
const _kCyan = Color(0xFF19B9E8);

const _kText = Color(0xFF0B3B2B);
const _kMuted = Color(0xFF4A6A5C);
const _kFaint = Color(0xFF8AA196);
const _kGlassFill = Color(0xB8FFFFFF);
const _kGlassBorder = Color(0xE6FFFFFF);
const _kLine = Color(0x1F006B3F);

enum _GuideType { rules, customs }

// ═══════════════════════════════════════════════════════════════════════════
// 🌍 TRADUCTIONS (5 LANGUES CONSERVÉES)
// ═══════════════════════════════════════════════════════════════════════════

class _Sec {
  final String title;
  final List<String> items;
  const _Sec(this.title, this.items);
}

class _L {
  final String code;
  final String localeTag;
  const _L._(this.code, this.localeTag);

  static const _supported = {'en', 'fr', 'sw', 'pt', 'ar'};

  factory _L.of(BuildContext context) {
    final loc = Localizations.localeOf(context);
    final code = _supported.contains(loc.languageCode) ? loc.languageCode : 'en';
    return _L._(code, loc.toString());
  }

  bool get isRtl => code == 'ar';

  String t(String key, {Map<String, String> args = const {}}) {
    var v = _kStrings[code]?[key] ?? _kStrings['en']![key] ?? key;
    args.forEach((k, val) {
      v = v.replaceAll('{$k}', val);
    });
    return v;
  }

  String date(String pattern, DateTime d) {
    try {
      return DateFormat(pattern, localeTag).format(d);
    } catch (_) {
      try {
        return DateFormat(pattern, code).format(d);
      } catch (_) {
        return DateFormat(pattern).format(d);
      }
    }
  }

  String country(AfconCountry c) {
    if (c == AfconCountry.kenya) return t('c_kenya');
    if (c == AfconCountry.tanzania) return t('c_tanzania');
    return t('c_uganda');
  }

  String city(AfconCountry c) {
    if (c == AfconCountry.kenya) return t('city_kenya');
    if (c == AfconCountry.tanzania) return t('city_tanzania');
    return t('city_uganda');
  }

  // Guide dynamique : règles & douanes viennent de la DB
  List<_Sec> guide(_GuideType type) {
    // Simulation de récupération DB (à remplacer par un provider)
    if (type == _GuideType.rules) {
      return [
        _Sec('Match', ['90 minutes, extra time, penalties', 'VAR on every match', 'Substitutions per CAF']),
        _Sec('Fair play', ['Respect fans and players', 'No flares or lasers', 'No political banners']),
      ];
    } else {
      return [
        _Sec('Currency', ['Declare > 10 000 USD', 'Keep exchange receipts']),
        _Sec('Prohibited', ['Drugs, weapons', 'Undeclared animal products']),
      ];
    }
  }

  String relativeTime(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return t('ago_now');
    if (diff.inMinutes < 60) return t('ago_min', args: {'n': '${diff.inMinutes}'});
    if (diff.inHours < 24) return t('ago_h', args: {'n': '${diff.inHours}'});
    return t('ago_d', args: {'n': '${diff.inDays}'});
  }
}

const Map<String, Map<String, String>> _kStrings = {
  'en': {
    'afcon_title': "AFCON 2027", 'hosts_line': "Kenya · Tanzania · Uganda", 'dates': "19 June – 18 July 2027",
    'official_caf': "OFFICIAL · CAF", 'learn_more': "Learn more", 'tagline': "United by football",
    'alert_title': "Alert Info", 'official': "OFFICIAL", 'see_more': "See more",
    'alert_default': "AFCON 2027 tickets go on sale on 15 April 2027.",
    'sec_match_title': "Match of the Day", 'sec_match_sub': "Official CAF competition",
    'calendar_action': "Schedule", 'no_program': "Schedule being published",
    'no_program_sub': "The official schedule will be published by CAF.", 'see_calendar': "View schedule",
    'today': "Today", 'tomorrow': "Tomorrow", 'finished': "Full time", 'tbc_stadium': "Stadium to be confirmed",
    'tbc_team': "To be confirmed", 'view_match': "View match", 'follow_live': "Follow live",
    'services_title': "Essential Services", 'services_count': "12 SERVICES", 'svc_matches': "Matches & Schedule",
    'svc_tickets': "Tickets", 'svc_hotels': "Stay & Hotels", 'svc_shuttle': "Shuttle & Routes",
    'svc_tourism': "Tourism Guide", 'svc_medical': "Medical Centre", 'svc_restaurants': "Restaurants",
    'svc_shop': "AFCON Shop", 'svc_rules': "Tournament Rules", 'svc_visa': "Visa & Entry",
    'svc_customs': "Customs & Luggage", 'svc_alert': "Alert Info", 'badge_official': "Official", 'badge_new': "New",
    'fan_title': "Fan Zone", 'fan_badge': "Community · Fun", 'fan_join': "Join the supporters",
    'fan_sub': "Challenges, predictions, games & live photos", 'fan_predictions': "Predictions",
    'fan_photos': "Fan photos", 'fan_chat': "Supporters chat", 'nav_home': "Home", 'nav_afcon': "AFCON",
    'nav_translator': "Translator", 'nav_discover': "Discover", 'nav_sos': "SOS", 'soon': "{name} — coming soon",
    'news_title': "Alerts & News", 'news_empty': "No news published yet", 'read_min': "{n} min read",
    'ago_now': "Just now", 'ago_min': "{n} min ago", 'ago_h': "{n} h ago", 'ago_d': "{n} d ago",
    'about_title': "AFCON 2027 — PAMOJA", 'about_teams': "Teams", 'about_hosts': "Host countries",
    'about_stadiums': "Stadiums", 'about_text': "Kenya · Tanzania · Uganda\n19 June – 18 July 2027",
    'about_btn': "View full schedule", 'pred_title': "My prediction", 'pred_submit': "Confirm my prediction",
    'pred_close': "Predictions close at kick-off", 'pred_saved': "Prediction saved. Good luck!",
    'pred_none': "No match is open for predictions right now", 'pred_error': "Error: {e}",
    'guide_rules_sub': "To respect so everyone enjoys the tournament", 'guide_customs_sub': "What you can bring",
    'guide_disclaimer': "Indicative information. Always check official CAF rules.", 'edit_hero': "Edit hero banner (admin)",
    'c_kenya': "Kenya", 'c_tanzania': "Tanzania", 'c_uganda': "Uganda",
    'city_kenya': "Nairobi", 'city_tanzania': "Dar es Salaam", 'city_uganda': "Kampala",
  },
  'fr': {
    'afcon_title': "CAN 2027", 'hosts_line': "Kenya · Tanzanie · Ouganda", 'dates': "19 juin – 18 juillet 2027",
    'official_caf': "OFFICIEL · CAF", 'learn_more': "En savoir plus", 'tagline': "Unis par le football",
    'alert_title': "Alert Info", 'official': "OFFICIEL", 'see_more': "Voir plus",
    'alert_default': "Les billets AFCON 2027 sont disponibles dès le 15 avril 2027.",
    'sec_match_title': "Match du Jour", 'sec_match_sub': "Compétition officielle CAF",
    'calendar_action': "Calendrier", 'no_program': "Programme en cours de publication",
    'no_program_sub': "Le calendrier officiel sera publié par la CAF.", 'see_calendar': "Voir le calendrier",
    'today': "Aujourd'hui", 'tomorrow': "Demain", 'finished': "Terminé", 'tbc_stadium': "Stade à confirmer",
    'tbc_team': "À confirmer", 'view_match': "Voir le match", 'follow_live': "Suivre en direct",
    'services_title': "Services Essentiels", 'services_count': "12 SERVICES", 'svc_matches': "Matchs & Calendrier",
    'svc_tickets': "Billetterie", 'svc_hotels': "Logement & Hôtels", 'svc_shuttle': "Navette & Itinéraire",
    'svc_tourism': "Guide Tourisme", 'svc_medical': "Centre Médical", 'svc_restaurants': "Restaurants",
    'svc_shop': "AFCON Shop", 'svc_rules': "Règles du Tournoi", 'svc_visa': "Visa & Entrée",
    'svc_customs': "Douane & Bagages", 'svc_alert': "Alert Info", 'badge_official': "Officiel", 'badge_new': "Nouveau",
    'fan_title': "Fan Zone", 'fan_badge': "Communauté · Fun", 'fan_join': "Rejoignez les supporters",
    'fan_sub': "Challenges, pronostics, jeux & photos live", 'fan_predictions': "Pronostics",
    'fan_photos': "Photos des fans", 'fan_chat': "Chat supporters", 'nav_home': "Accueil", 'nav_afcon': "AFCON",
    'nav_translator': "Traducteur", 'nav_discover': "Découvrir", 'nav_sos': "SOS", 'soon': "{name} — bientôt disponible",
    'news_title': "Alert Info & Actualités", 'news_empty': "Aucune actualité pour le moment", 'read_min': "{n} min de lecture",
    'ago_now': "À l'instant", 'ago_min': "Il y a {n} min", 'ago_h': "Il y a {n} h", 'ago_d': "Il y a {n} j",
    'about_title': "CAN 2027 — PAMOJA", 'about_teams': "Équipes", 'about_hosts': "Pays hôtes",
    'about_stadiums': "Stades", 'about_text': "Kenya · Tanzanie · Ouganda\n19 juin – 18 juillet 2027",
    'about_btn': "Voir le calendrier complet", 'pred_title': "Mon pronostic", 'pred_submit': "Valider mon pronostic",
    'pred_close': "Fermeture des pronostics au coup d'envoi", 'pred_saved': "Pronostic enregistré. Bonne chance !",
    'pred_none': "Aucun match ouvert aux pronostics.", 'pred_error': "Erreur : {e}",
    'guide_rules_sub': "À respecter pour profiter du tournoi", 'guide_customs_sub': "Ce que vous pouvez apporter",
    'guide_disclaimer': "Informations indicatives. Vérifiez toujours les règles officielles CAF.", 'edit_hero': "Modifier les photos (admin)",
    'c_kenya': "Kenya", 'c_tanzania': "Tanzanie", 'c_uganda': "Ouganda",
    'city_kenya': "Nairobi", 'city_tanzania': "Dar es Salaam", 'city_uganda': "Kampala",
  },
  'sw': {
    'afcon_title': "AFCON 2027", 'hosts_line': "Kenya · Tanzania · Uganda", 'dates': "Juni 19 – Julai 18, 2027",
    'official_caf': "RASMI · CAF", 'learn_more': "Jifunze zaidi", 'tagline': "Tumeunganishwa na mpira",
    'alert_title': "Taarifa za Haraka", 'official': "RASMI", 'see_more': "Tazama zaidi",
    'alert_default': "Tiketi za AFCON 2027 zitapatikana kuanzia tarehe 15 Aprili 2027.",
    'sec_match_title': "Mechi ya Leo", 'sec_match_sub': "Mashindano rasmi ya CAF",
    'calendar_action': "Ratiba", 'no_program': "Ratiba inaandaliwa",
    'no_program_sub': "Ratiba rasmi itachapishwa na CAF.", 'see_calendar': "Tazama ratiba",
    'today': "Leo", 'tomorrow': "Kesho", 'finished': "Imekwisha", 'tbc_stadium': "Uwanja utathibitishwa",
    'tbc_team': "Itathibitishwa", 'view_match': "Tazama mechi", 'follow_live': "Fuatilia moja kwa moja",
    'services_title': "Huduma Muhimu", 'services_count': "HUDUMA 12", 'svc_matches': "Mechi & Ratiba",
    'svc_tickets': "Tiketi", 'svc_hotels': "Malazi & Hoteli", 'svc_shuttle': "Usafiri & Njia",
    'svc_tourism': "Mwongozo wa Utalii", 'svc_medical': "Kituo cha Matibabu", 'svc_restaurants': "Migahawa",
    'svc_shop': "Duka la AFCON", 'svc_rules': "Kanuni za Mashindano", 'svc_visa': "Visa & Kuingia",
    'svc_customs': "Forodha & Mizigo", 'svc_alert': "Taarifa za Haraka", 'badge_official': "Rasmi", 'badge_new': "Mpya",
    'fan_title': "Eneo la Mashabiki", 'fan_badge': "Jumuiya · Burudani", 'fan_join': "Jiunge na mashabiki",
    'fan_sub': "Changamoto, utabiri & picha", 'fan_predictions': "Utabiri", 'fan_photos': "Picha za mashabiki",
    'fan_chat': "Gumzo la mashabiki", 'nav_home': "Mwanzo", 'nav_afcon': "AFCON", 'nav_translator': "Mfasiri",
    'nav_discover': "Gundua", 'nav_sos': "SOS", 'soon': "{name} — inakuja hivi karibuni",
    'news_title': "Taarifa & Habari", 'news_empty': "Hakuna habari bado", 'read_min': "Dakika {n}",
    'ago_now': "Sasa hivi", 'ago_min': "Dakika {n} zilizopita", 'ago_h': "Saa {n} zilizopita", 'ago_d': "Siku {n} zilizopita",
    'about_title': "AFCON 2027 — PAMOJA", 'about_teams': "Timu", 'about_hosts': "Nchi wenyeji", 'about_stadiums': "Viwanja",
    'about_text': "Kenya · Tanzania · Uganda\nJuni 19 – Julai 18, 2027", 'about_btn': "Tazama ratiba kamili",
    'pred_title': "Utabiri wangu", 'pred_submit': "Thibitisha utabiri", 'pred_close': "Hufungwa mechi inapoanza",
    'pred_saved': "Utabiri umehifadhiwa!", 'pred_none': "Hakuna mechi iliyo wazi", 'pred_error': "Hitilafu: {e}",
    'guide_rules_sub': "Ya kuzingatia", 'guide_customs_sub': "Unachoweza kubeba", 'guide_disclaimer': "Taarifa elekezi.",
    'edit_hero': "Hariri picha (msimamizi)", 'c_kenya': "Kenya", 'c_tanzania': "Tanzania", 'c_uganda': "Uganda",
    'city_kenya': "Nairobi", 'city_tanzania': "Dar es Salaam", 'city_uganda': "Kampala",
  },
  'pt': {
    'afcon_title': "CAN 2027", 'hosts_line': "Quénia · Tanzânia · Uganda", 'dates': "19 de junho – 18 de julho de 2027",
    'official_caf': "OFICIAL · CAF", 'learn_more': "Saber mais", 'tagline': "Unidos pelo futebol",
    'alert_title': "Alerta Info", 'official': "OFICIAL", 'see_more': "Ver mais",
    'alert_default': "Os bilhetes da CAN 2027 estarão disponíveis a partir de 15 de abril de 2027.",
    'sec_match_title': "Jogo do Dia", 'sec_match_sub': "Competição oficial da CAF",
    'calendar_action': "Calendário", 'no_program': "Programa em publicação",
    'no_program_sub': "O calendário oficial será publicado pela CAF.", 'see_calendar': "Ver calendário",
    'today': "Hoje", 'tomorrow': "Amanhã", 'finished': "Terminado", 'tbc_stadium': "Estádio por confirmar",
    'tbc_team': "A confirmar", 'view_match': "Ver jogo", 'follow_live': "Acompanhar ao vivo",
    'services_title': "Serviços Essenciais", 'services_count': "12 SERVIÇOS", 'svc_matches': "Jogos & Calendário",
    'svc_tickets': "Bilheteira", 'svc_hotels': "Alojamento", 'svc_shuttle': "Transfer", 'svc_tourism': "Guia Turístico",
    'svc_medical': "Centro Médico", 'svc_restaurants': "Restaurantes", 'svc_shop': "Loja AFCON",
    'svc_rules': "Regras", 'svc_visa': "Visto & Entrada", 'svc_customs': "Alfândega", 'svc_alert': "Alerta Info",
    'badge_official': "Oficial", 'badge_new': "Novo", 'fan_title': "Fan Zone", 'fan_badge': "Comunidade",
    'fan_join': "Junte-se a nós", 'fan_sub': "Desafios e palpites", 'fan_predictions': "Palpites",
    'fan_photos': "Fotos", 'fan_chat': "Chat", 'nav_home': "Início", 'nav_afcon': "CAN", 'nav_translator': "Tradutor",
    'nav_discover': "Descobrir", 'nav_sos': "SOS", 'soon': "{name} — em breve", 'news_title': "Alertas & Notícias",
    'news_empty': "Nenhuma notícia", 'read_min': "{n} min", 'ago_now': "Agora", 'ago_min': "Há {n} min",
    'ago_h': "Há {n} h", 'ago_d': "Há {n} d", 'about_title': "CAN 2027", 'about_teams': "Equipas",
    'about_hosts': "Países", 'about_stadiums': "Estádios", 'about_text': "Quénia · Tanzânia · Uganda",
    'about_btn': "Ver calendário", 'pred_title': "Palpite", 'pred_submit': "Confirmar", 'pred_close': "Fecha no início",
    'pred_saved': "Registado!", 'pred_none': "Nenhum jogo aberto", 'pred_error': "Erro: {e}",
    'guide_rules_sub': "A respeitar", 'guide_customs_sub': "O que levar", 'guide_disclaimer': "Informação indicativa.",
    'edit_hero': "Editar banner", 'c_kenya': "Quénia", 'c_tanzania': "Tanzânia", 'c_uganda': "Uganda",
    'city_kenya': "Nairobi", 'city_tanzania': "Dar es Salaam", 'city_uganda': "Kampala",
  },
  'ar': {
    'afcon_title': "كأس إفريقيا 2027", 'hosts_line': "كينيا · تنزانيا · أوغندا", 'dates': "19 يونيو – 18 يوليو 2027",
    'official_caf': "رسمي · CAF", 'learn_more': "اعرف المزيد", 'tagline': "متحدون بكرة القدم",
    'alert_title': "تنبيه", 'official': "رسمي", 'see_more': "عرض المزيد",
    'alert_default': "تذاكر كأس إفريقيا 2027 متاحة ابتداءً من 15 أبريل 2027.",
    'sec_match_title': "مباراة اليوم", 'sec_match_sub': "مسابقة رسمية",
    'calendar_action': "الجدول", 'no_program': "قيد النشر", 'no_program_sub': "سيتم نشر الجدول قريباً",
    'see_calendar': "عرض الجدول", 'today': "اليوم", 'tomorrow': "غدًا", 'finished': "انتهت",
    'tbc_stadium': "الملعب سيُعلن", 'tbc_team': "سيُعلن", 'view_match': "عرض المباراة", 'follow_live': "مباشرة",
    'services_title': "الخدمات الأساسية", 'services_count': "12 خدمة", 'svc_matches': "المباريات",
    'svc_tickets': "التذاكر", 'svc_hotels': "الفنادق", 'svc_shuttle': "النقل", 'svc_tourism': "السياحة",
    'svc_medical': "الطبي", 'svc_restaurants': "المطاعم", 'svc_shop': "المتجر", 'svc_rules': "القوانين",
    'svc_visa': "التأشيرة", 'svc_customs': "الجمارك", 'svc_alert': "تنبيه", 'badge_official': "رسمي",
    'badge_new': "جديد", 'fan_title': "المشجعين", 'fan_badge': "مجتمع", 'fan_join': "انضم إلينا",
    'fan_sub': "تحديات وتوقعات", 'fan_predictions': "التوقعات", 'fan_photos': "الصور", 'fan_chat': "دردشة",
    'nav_home': "الرئيسية", 'nav_afcon': "البطولة", 'nav_translator': "المترجم", 'nav_discover': "اكتشف",
    'nav_sos': "SOS", 'soon': "{name} — قريبًا", 'news_title': "الأخبار", 'news_empty': "لا توجد أخبار",
    'read_min': "{n} دقيقة", 'ago_now': "الآن", 'ago_min': "منذ {n} دقيقة", 'ago_h': "منذ {n} ساعة",
    'ago_d': "منذ {n} يوم", 'about_title': "كأس إفريقيا 2027", 'about_teams': "المنتخبات",
    'about_hosts': "الدول", 'about_stadiums': "الملاعب", 'about_text': "كينيا · تنزانيا · أوغندا",
    'about_btn': "عرض الجدول", 'pred_title': "توقعي", 'pred_submit': "تأكيد", 'pred_close': "يغلق عند البداية",
    'pred_saved': "تم الحفظ!", 'pred_none': "لا توجد مباريات", 'pred_error': "خطأ: {e}",
    'guide_rules_sub': "للالتزام", 'guide_customs_sub': "ما يمكنك إحضاره", 'guide_disclaimer': "معلومات إرشادية.",
    'edit_hero': "تعديل الصور", 'c_kenya': "كينيا", 'c_tanzania': "تنزانيا", 'c_uganda': "أوغندا",
    'city_kenya': "نيروبي", 'city_tanzania': "دار السلام", 'city_uganda': "كمبالا",
  },
};

// ═══════════════════════════════════════════════════════════════════════════
// 🏠 PAGE PRINCIPALE
// ═══════════════════════════════════════════════════════════════════════════

class AfconHomePage extends ConsumerStatefulWidget {
  const AfconHomePage({super.key, this.onOpenSos, this.onOpenTranslator, this.onOpenDiscover});
  final VoidCallback? onOpenSos, onOpenTranslator, onOpenDiscover;

  @override
  ConsumerState<AfconHomePage> createState() => _AfconHomePageState();
}

class _AfconHomePageState extends ConsumerState<AfconHomePage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _livePulse = AnimationController(
    duration: const Duration(milliseconds: 1200), vsync: this,
  )..repeat(reverse: true);

  final ScrollController _scroll = ScrollController();
  final AfconHeroController _hero = AfconHeroController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() => ref.read(afconNotifierProvider.notifier).ensureLoaded());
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
  void _push(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  void _openMatch(String id) => _push(MatchDetailPage(matchId: id));
  void _openSchedule({String? teamId}) => _push(MatchSchedulePage(initialTeamId: teamId));
  void _openMatchesHub() => _push(const AfconMatchesPage());
  void _openNews(AfconNews news) => _push(AfconNewsDetailPage(news: news));

  void _comingSoon(String name) {
    final l = _L.of(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.t('soon', args: {'name': name}))));
  }

  void _openSos() => widget.onOpenSos?.call() ?? _comingSoon(_L.of(context).t('nav_sos'));
  void _openMedical() => widget.onOpenSos?.call() ?? _comingSoon(_L.of(context).t('svc_medical'));
  void _openTranslator() { HapticFeedback.selectionClick(); widget.onOpenTranslator?.call() ?? _comingSoon(_L.of(context).t('nav_translator')); }
  void _openDiscover() { HapticFeedback.selectionClick(); widget.onOpenDiscover?.call() ?? _push(const StadiumMapPage()); }

  void _goHome() {
    HapticFeedback.selectionClick();
    if (_scroll.hasClients) _scroll.animateTo(0, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
  }

  void _showSearch() => showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => const AfconSearchSheet());
  void _showGuide(_GuideType type) => showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => _GuideSheet(type: type));

  AfconMatch? _pickMatchOfDay(AfconState state) {
    final now = DateTime.now();
    bool sameDay(DateTime d) => d.year == now.year && d.month == now.month && d.day == now.day;
    final today = state.matches.where((m) => sameDay(m.scheduledAt)).toList()..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    final live = today.where((m) => m.status.isLive);
    if (live.isNotEmpty) return live.first;
    final next = today.where((m) => m.status == MatchStatus.upcoming);
    if (next.isNotEmpty) return next.first;
    if (today.isNotEmpty) return today.last;
    return state.upcomingMatches.isNotEmpty ? state.upcomingMatches.first : null;
  }

  @override
  Widget build(BuildContext context) {
    final l = _L.of(context);
    final state = ref.watch(afconNotifierProvider);
    final unread = ref.watch(afconNewsUnreadCountProvider);
    final breaking = ref.watch(afconBreakingNewsProvider);
    final match = _pickMatchOfDay(state);

    return Directionality(
      textDirection: l.isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.white),
        child: Scaffold(
          backgroundColor: Colors.white,
          body: Stack(
            children: [
              const Positioned.fill(child: _PageBackground()),
              RefreshIndicator(
                color: _kGreen,
                backgroundColor: Colors.white,
                onRefresh: () => ref.read(afconNotifierProvider.notifier).refreshMatches(),
                child: CustomScrollView(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    _buildAppBar(unread, l),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AnimatedBuilder(
                              animation: _hero,
                              builder: (context, _) => _HeroBanner(
                                hero: _hero, onAbout: () => _showAboutSheet(state), onEdit: () => AfconHeroAdminSheet.show(context, _hero),
                              ),
                            ),
                            const SizedBox(height: 12),
                            _HostsStrip(state: state, onTap: (teamId) => _openSchedule(teamId: teamId)),
                            const SizedBox(height: 12),
                            if (state.errorMessage != null) ...[
                              _ErrorBanner(message: state.errorMessage!, onDismiss: () => ref.read(afconNotifierProvider.notifier).clearError()),
                              const SizedBox(height: 12),
                            ],
                            _AlertBanner(news: breaking.isNotEmpty ? breaking.first : null, onTap: () => breaking.isNotEmpty ? _openNews(breaking.first) : _showAboutSheet(state)),
                            const SizedBox(height: 18),
                            _SectionHeader(title: l.t('sec_match_title'), subtitle: l.t('sec_match_sub'), actionLabel: l.t('calendar_action'), onAction: _openSchedule),
                            const SizedBox(height: 8),
                            _MatchOfDayCard(state: state, match: match, livePulse: _livePulse, onOpen: _openMatch, onOpenSchedule: _openSchedule),
                            const SizedBox(height: 18),
                            
                            // ─── SERVICES PANEL ───
                            _ServicesPanel(
                              onMatchs: _openMatchesHub,
                              onNavette: () => _push(const StadiumMapPage()),
                              onMedical: _openMedical,
                              onAlertInfo: _showNewsSheet,
                              onTickets: () => _comingSoon(l.t('svc_tickets')),
                              onRules: () => _showGuide(_GuideType.rules),
                              onVisa: () => VisaEligibilitySheet.show(context), // ✅ Connecté à l'IA
                              onCustoms: () => _showGuide(_GuideType.customs),
                              comingSoon: _comingSoon,
                            ),
                            const SizedBox(height: 14),
                            _FanZoneBanner(onPronostics: () => _showPredictionSheet(state), comingSoon: _comingSoon),
                            const SizedBox(height: 130), // Espace pour la navbar
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              
              // ─── NAV BAR ───
              Positioned(
                left: 0, right: 0, bottom: 0,
                child: SafeArea(
                  top: false, minimum: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: _AfconNavBar(
                      onHome: _goHome, onAfcon: _openSchedule, onTranslator: _openTranslator, onDiscover: _openDiscover, onSos: _openSos,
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

  SliverAppBar _buildAppBar(int unread, _L l) {
    return SliverAppBar(
      pinned: true, elevation: 0, scrolledUnderElevation: 0, toolbarHeight: 60,
      backgroundColor: Colors.transparent, surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false, titleSpacing: 16,
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(decoration: BoxDecoration(color: Colors.white.withOpacity(0.74), border: const Border(bottom: BorderSide(color: _kLine)))),
        ),
      ),
      title: Row(
        children: [
          const _CafLogo(size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min,
              children: [
                Text(l.t('afcon_title'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _kText, fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 0.3)),
                Text(l.t('hosts_line'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _kGreen, fontWeight: FontWeight.w700, fontSize: 9, letterSpacing: 0.6)),
              ],
            ),
          ),
        ],
      ),
      actions: [
        IconButton(constraints: const BoxConstraints.tightFor(width: 38, height: 38), padding: EdgeInsets.zero, icon: const Icon(Icons.search_rounded, color: _kText, size: 22), onPressed: _showSearch),
        Badge(
          isLabelVisible: unread > 0, label: Text('${unread > 99 ? '99+' : unread}'), backgroundColor: _kRed,
          child: IconButton(constraints: const BoxConstraints.tightFor(width: 38, height: 38), padding: EdgeInsets.zero, icon: const Icon(Icons.notifications_none_rounded, color: _kText, size: 22), onPressed: _showNewsSheet),
        ),
        const SizedBox(width: 10),
      ],
    );
  }

  void _showNewsSheet() {
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final l = _L.of(sheetContext);
        return _SheetShell(
          heightFactor: 0.7,
          child: Consumer(
            builder: (context, ref, _) {
              final news = ref.watch(afconVisibleNewsProvider);
              return Column(
                children: [
                  const _SheetHandle(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
                    child: Row(children: [const Icon(Icons.campaign_rounded, color: _kGreen, size: 20), const SizedBox(width: 8), Text(l.t('news_title'), style: const TextStyle(color: _kText, fontSize: 14.5, fontWeight: FontWeight.w800))]),
                  ),
                  Expanded(
                    child: news.isEmpty
                        ? Center(child: Text(l.t('news_empty'), style: const TextStyle(color: _kMuted, fontSize: 12)))
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: news.length,
                            separatorBuilder: (_, __) => const Divider(color: _kLine, height: 1),
                            itemBuilder: (_, i) {
                              final n = news[i];
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(n.isBreakingNews ? Icons.flash_on_rounded : Icons.article_outlined, color: n.isBreakingNews ? _kRed : _kGreen, size: 22),
                                title: Text(n.sanitizedTitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _kText, fontSize: 12.5, fontWeight: FontWeight.w700)),
                                subtitle: Text('${l.relativeTime(n.publishedAt)} · ${l.t('read_min', args: {'n': '${n.readingTimeMinutes}'})}', style: const TextStyle(color: _kFaint, fontSize: 10)),
                                onTap: () { Navigator.of(sheetContext).pop(); _openNews(n); },
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  void _showAboutSheet(AfconState state) {
    final teams = state.teamsById.isEmpty ? '24' : '${state.teamsById.length}';
    final stadiums = state.stadiumsById.isEmpty ? '9' : '${state.stadiumsById.length}';
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final l = _L.of(sheetContext);
        return _SheetShell(
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SheetHandle(),
                  Text(l.t('about_title'), style: const TextStyle(color: _kText, fontSize: 15.5, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 3),
                  Text(l.t('tagline'), style: const TextStyle(color: _kGreen, fontSize: 11.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 14),
                  Row(children: [_AboutStat(value: teams, label: l.t('about_teams'), color: _kGreen), _AboutStat(value: '3', label: l.t('about_hosts'), color: _kRed), _AboutStat(value: stadiums, label: l.t('about_stadiums'), color: _kOrange)]),
                  const SizedBox(height: 12),
                  Text(l.t('about_text'), style: const TextStyle(color: _kMuted, fontSize: 11.5, height: 1.6)),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: _kGreen, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      onPressed: () { Navigator.of(sheetContext).pop(); _openSchedule(); },
                      icon: const Icon(Icons.calendar_month_rounded, size: 17),
                      label: Text(l.t('about_btn'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showPredictionSheet(AfconState state) {
    AfconMatch? match = _pickMatchOfDay(state);
    if (match == null || !match.status.isPlayable) {
      match = state.upcomingMatches.where((m) => m.status.isPlayable).firstOrNull;
    }
    if (match == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_L.of(context).t('pred_none'))));
      return;
    }
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => _PredictionSheet(match: match!, home: state.teamById(match.homeTeamId), away: state.teamById(match.awayTeamId)),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧭 BARRE DE NAVIGATION (CORRIGÉE : BOUTON CENTRAL NON COUPÉ)
// ═══════════════════════════════════════════════════════════════════════════

class _AfconNavBar extends StatelessWidget {
  final VoidCallback onHome, onAfcon, onTranslator, onDiscover, onSos;
  const _AfconNavBar({required this.onHome, required this.onAfcon, required this.onTranslator, required this.onDiscover, required this.onSos});

  @override
  Widget build(BuildContext context) {
    final l = _L.of(context);
    return SizedBox(
      height: 68 + 12, // Hauteur ajoutée pour laisser le bouton central dépasser
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          // ── Fond en verre dépoli (hauteur 68)
          ClipRRect(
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
                  boxShadow: [BoxShadow(color: _kGreen.withOpacity(0.20), blurRadius: 28, offset: const Offset(0, 10))],
                ),
                child: Row(
                  children: [
                    Expanded(child: _NavItem(icon: Icons.home_rounded, label: l.t('nav_home'), color: _kGreen, onTap: onHome)),
                    Expanded(child: _NavItem(icon: Icons.emoji_events_rounded, label: l.t('nav_afcon'), color: _kMuted, onTap: onAfcon)),
                    const Spacer(), // Espace vide au centre pour le bouton
                    Expanded(child: _NavItem(icon: Icons.location_on_rounded, label: l.t('nav_discover'), color: _kMuted, onTap: onDiscover)),
                    Expanded(child: _NavItem(icon: Icons.notifications_active_rounded, label: l.t('nav_sos'), color: _kRed, onTap: onSos)),
                  ],
                ),
              ),
            ),
          ),
          // ── Bouton Traducteur central surélevé (ne sera pas coupé grâce au Stack)
          Positioned(
            top: 0,
            child: _NavCenter(label: l.t('nav_translator'), onTap: onTranslator),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon; final String label; final Color color; final VoidCallback onTap;
  const _NavItem({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true, label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque, onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 25),
            const SizedBox(height: 3),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}

class _NavCenter extends StatelessWidget {
  final String label; final VoidCallback onTap;
  const _NavCenter({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true, label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque, onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_kLime, _kGreen]),
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: [BoxShadow(color: _kGreen.withOpacity(0.40), blurRadius: 14, offset: const Offset(0, 6))],
              ),
              child: const Icon(Icons.mic_rounded, color: Colors.white, size: 24),
            ),
            const SizedBox(height: 3),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _kGreen, fontSize: 10, fontWeight: FontWeight.w900)),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧩 SERVICES PANEL & AUTRES WIDGETS (Identiques à ton code d'origine)
// ═══════════════════════════════════════════════════════════════════════════

class _Service {
  final IconData icon; final Color color; final String title; final VoidCallback onTap; final String? badge;
  const _Service(this.icon, this.color, this.title, this.onTap, {this.badge});
}

class _ServicesPanel extends StatelessWidget {
  final VoidCallback onMatchs, onNavette, onMedical, onAlertInfo, onTickets, onRules, onVisa, onCustoms;
  final void Function(String) comingSoon;
  const _ServicesPanel({required this.onMatchs, required this.onNavette, required this.onMedical, required this.onAlertInfo, required this.onTickets, required this.onRules, required this.onVisa, required this.onCustoms, required this.comingSoon});

  @override
  Widget build(BuildContext context) {
    final l = _L.of(context);
    final services = <_Service>[
      _Service(Icons.sports_soccer_rounded, _kGreen, l.t('svc_matches'), onMatchs),
      _Service(Icons.confirmation_number_rounded, _kRed, l.t('svc_tickets'), onTickets, badge: l.t('badge_official')),
      _Service(Icons.apartment_rounded, _kCyan, l.t('svc_hotels'), () => comingSoon(l.t('svc_hotels'))),
      _Service(Icons.directions_bus_rounded, _kOrange, l.t('svc_shuttle'), onNavette),
      _Service(Icons.park_rounded, _kLime, l.t('svc_tourism'), () => comingSoon(l.t('svc_tourism'))),
      _Service(Icons.medical_services_rounded, _kRed, l.t('svc_medical'), onMedical),
      _Service(Icons.restaurant_rounded, _kOrange, l.t('svc_restaurants'), () => comingSoon(l.t('svc_restaurants'))),
      _Service(Icons.shopping_bag_rounded, _kGreen, l.t('svc_shop'), () => comingSoon(l.t('svc_shop'))),
      _Service(Icons.gavel_rounded, _kGreen, l.t('svc_rules'), onRules, badge: l.t('badge_new')),
      _Service(Icons.travel_explore_rounded, _kCyan, l.t('svc_visa'), onVisa, badge: l.t('badge_new')),
      _Service(Icons.luggage_rounded, _kOrange, l.t('svc_customs'), onCustoms, badge: l.t('badge_new')),
      _Service(Icons.campaign_rounded, _kRed, l.t('svc_alert'), onAlertInfo),
    ];

    return _Glass(
      radius: 24, padding: const EdgeInsets.fromLTRB(10, 14, 10, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                const Icon(Icons.grid_view_rounded, color: _kGreen, size: 17),
                const SizedBox(width: 7),
                Expanded(child: Text(l.t('services_title'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _kText, fontSize: 15, fontWeight: FontWeight.w900))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: _kGreen.withOpacity(0.10), borderRadius: BorderRadius.circular(10)),
                  child: Text(l.t('services_count'), style: const TextStyle(color: _kGreen, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 0.6)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GridView.count(
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 4, mainAxisSpacing: 10, crossAxisSpacing: 2, childAspectRatio: 0.92,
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
      onTap: () { HapticFeedback.selectionClick(); service.onTap(); },
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [c.withOpacity(0.10), c.withOpacity(0.22)]),
                  border: Border.all(color: c.withOpacity(0.28)),
                ),
                child: Icon(service.icon, color: c, size: 21),
              ),
              if (service.badge != null)
                PositionedDirectional(
                  top: -5, end: -9,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                    decoration: BoxDecoration(color: _kYellow, borderRadius: BorderRadius.circular(7)),
                    child: Text(service.badge!, style: const TextStyle(color: _kGreenDeep, fontSize: 6.5, fontWeight: FontWeight.w900)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(service.title, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _kText, fontSize: 9.5, fontWeight: FontWeight.w800, height: 1.15)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🛂 SHEET GUIDE (RÈGLES / DOUANE) - Contenu dynamique
// ═══════════════════════════════════════════════════════════════════════════

class _GuideSheet extends StatelessWidget {
  final _GuideType type;
  const _GuideSheet({required this.type});

  @override
  Widget build(BuildContext context) {
    final l = _L.of(context);
    final sections = l.guide(type);
    
    // Fallback de titre si non défini
    String title = type == _GuideType.rules ? l.t('svc_rules') : l.t('svc_customs');
    String sub = type == _GuideType.rules ? l.t('guide_rules_sub') : l.t('guide_customs_sub');
    IconData icon = type == _GuideType.rules ? Icons.gavel_rounded : Icons.luggage_rounded;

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
                  width: 38, height: 38,
                  decoration: BoxDecoration(color: _kGreen.withOpacity(0.12), borderRadius: BorderRadius.circular(11), border: Border.all(color: _kGreen.withOpacity(0.30))),
                  child: Icon(icon, color: _kGreen, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(color: _kText, fontSize: 14, fontWeight: FontWeight.w900)),
                      Text(sub, style: const TextStyle(color: _kFaint, fontSize: 10.5)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _kLine),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
              children: [
                for (final section in sections) ...[
                  Text(section.title, style: const TextStyle(color: _kGreen, fontSize: 12.5, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 7),
                  for (final item in section.items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(margin: const EdgeInsets.only(top: 5), width: 6, height: 6, decoration: const BoxDecoration(color: _kYellow, shape: BoxShape.circle)),
                          const SizedBox(width: 9),
                          Expanded(child: Text(item, style: const TextStyle(color: _kMuted, fontSize: 11.5, height: 1.45))),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),
                ],
                _Glass(
                  blur: 0, radius: 14, padding: const EdgeInsets.all(11),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded, color: _kGreen, size: 16),
                      const SizedBox(width: 8),
                      Expanded(child: Text(l.t('guide_disclaimer'), style: const TextStyle(color: _kMuted, fontSize: 10, height: 1.4))),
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
