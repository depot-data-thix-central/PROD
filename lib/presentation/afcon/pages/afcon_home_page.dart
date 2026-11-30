// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/afcon_home_page.dart
// 🏠 HUB CAN 2027 « PAMOJA » — Design officiel CLAIR (Kenya · Tanzanie · Ouganda)
// ─ Fond blanc aux couleurs des 3 pays · verre dépoli blanc · charte CAF
// ─ Hero banner auto-scroll (photos éditables par l'ADMIN)
// ─ 12 services en grille 4 × 3 · Barre de navigation (Traducteur au centre)
// ─ 5 langues (EN · FR · SW · PT · AR) suivant la langue de l'app / du système
// ─ Aucun noir · zéro Timer de données (loop live du notifier)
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
// ✅ FIX : on importe aussi AfconMatchesPage pour router le bouton
//    « Matchs & Calendrier » vers le Hub complet (6 rubriques).
import 'afcon_matches_page.dart' show AfconMatchesPage, AfconSearchSheet;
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

enum _GuideType { rules, visa, customs }

// ═══════════════════════════════════════════════════════════════════════════
// 🌍 TRADUCTIONS — EN · FR · SW · PT · AR (repli : anglais)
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

  /// Langue de l'app (= langue du système si « Par défaut du système »).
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

  List<_Sec> guide(_GuideType type) =>
      _kGuides[code]?[type.name] ?? _kGuides['en']![type.name]!;

  String relativeTime(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return t('ago_now');
    if (diff.inMinutes < 60) return t('ago_min', args: {'n': '${diff.inMinutes}'});
    if (diff.inHours < 24) return t('ago_h', args: {'n': '${diff.inHours}'});
    return t('ago_d', args: {'n': '${diff.inDays}'});
  }
}

const Map<String, Map<String, String>> _kStrings = {
  // ───────────────────────── ENGLISH ─────────────────────────
  'en': {
    'afcon_title': "AFCON 2027",
    'hosts_line': "Kenya · Tanzania · Uganda",
    'dates': "19 June – 18 July 2027",
    'official_caf': "OFFICIAL · CAF",
    'learn_more': "Learn more",
    'tagline': "United by football, united by Africa",
    'alert_title': "Alert Info",
    'official': "OFFICIAL",
    'see_more': "See more",
    'alert_default': "AFCON 2027 tickets go on sale on 15 April 2027.",
    'sec_match_title': "Match of the Day",
    'sec_match_sub': "Official CAF competition",
    'calendar_action': "Schedule",
    'no_program': "Schedule being published",
    'no_program_sub': "The official schedule will be published by CAF.",
    'see_calendar': "View schedule",
    'today': "Today",
    'tomorrow': "Tomorrow",
    'finished': "Full time",
    'tbc_stadium': "Stadium to be confirmed",
    'tbc_team': "To be confirmed",
    'view_match': "View match",
    'follow_live': "Follow live",
    'services_title': "Essential Services",
    'services_count': "12 SERVICES",
    'svc_matches': "Matches & Schedule",
    'svc_tickets': "Tickets",
    'svc_hotels': "Stay & Hotels",
    'svc_shuttle': "Shuttle & Routes",
    'svc_tourism': "Tourism Guide",
    'svc_medical': "Medical Centre",
    'svc_restaurants': "Restaurants",
    'svc_shop': "AFCON Shop",
    'svc_rules': "Tournament Rules",
    'svc_visa': "Visa & Entry",
    'svc_customs': "Customs & Luggage",
    'svc_alert': "Alert Info",
    'badge_official': "Official",
    'badge_new': "New",
    'fan_title': "Fan Zone",
    'fan_badge': "Community · Fun",
    'fan_join': "Join the supporters",
    'fan_sub': "Challenges, predictions, games & live photos",
    'fan_predictions': "Predictions",
    'fan_photos': "Fan photos",
    'fan_chat': "Supporters chat",
    'nav_home': "Home",
    'nav_afcon': "AFCON",
    'nav_translator': "Translator",
    'nav_discover': "Discover",
    'nav_sos': "SOS",
    'soon': "{name} — coming soon",
    'news_title': "Alerts & News",
    'news_empty': "No news published yet",
    'read_min': "{n} min read",
    'ago_now': "Just now",
    'ago_min': "{n} min ago",
    'ago_h': "{n} h ago",
    'ago_d': "{n} d ago",
    'about_title': "AFCON 2027 — PAMOJA",
    'about_teams': "Teams",
    'about_hosts': "Host countries",
    'about_stadiums': "Stadiums",
    'about_text': "Kenya · Tanzania · Uganda\n19 June – 18 July 2027\n\"Pamoja\" means \"Together\" in Swahili.",
    'about_btn': "View full schedule",
    'pred_title': "My prediction",
    'pred_submit': "Confirm my prediction",
    'pred_close': "Predictions close at kick-off",
    'pred_saved': "Prediction saved. Good luck!",
    'pred_none': "No match is open for predictions right now",
    'pred_error': "Error: {e}",
    'guide_rules_sub': "To respect so everyone enjoys the tournament",
    'guide_visa_sub': "Check your documents before departing",
    'guide_customs_sub': "What you can bring",
    'guide_disclaimer': "Indicative information. Always check official CAF rules and consular websites before you travel.",
    'edit_hero': "Edit hero banner photos (admin)",
    'c_kenya': "Kenya",
    'c_tanzania': "Tanzania",
    'c_uganda': "Uganda",
    'city_kenya': "Nairobi",
    'city_tanzania': "Dar es Salaam",
    'city_uganda': "Kampala",
  },

  // ───────────────────────── FRANÇAIS ─────────────────────────
  'fr': {
    'afcon_title': "CAN 2027",
    'hosts_line': "Kenya · Tanzanie · Ouganda",
    'dates': "19 juin – 18 juillet 2027",
    'official_caf': "OFFICIEL · CAF",
    'learn_more': "En savoir plus",
    'tagline': "Unis par le football, unis par l'Afrique",
    'alert_title': "Alert Info",
    'official': "OFFICIEL",
    'see_more': "Voir plus",
    'alert_default': "Les billets AFCON 2027 sont disponibles dès le 15 avril 2027.",
    'sec_match_title': "Match du Jour",
    'sec_match_sub': "Compétition officielle CAF",
    'calendar_action': "Calendrier",
    'no_program': "Programme en cours de publication",
    'no_program_sub': "Le calendrier officiel sera publié par la CAF.",
    'see_calendar': "Voir le calendrier",
    'today': "Aujourd'hui",
    'tomorrow': "Demain",
    'finished': "Terminé",
    'tbc_stadium': "Stade à confirmer",
    'tbc_team': "À confirmer",
    'view_match': "Voir le match",
    'follow_live': "Suivre en direct",
    'services_title': "Services Essentiels",
    'services_count': "12 SERVICES",
    'svc_matches': "Matchs & Calendrier",
    'svc_tickets': "Billetterie",
    'svc_hotels': "Logement & Hôtels",
    'svc_shuttle': "Navette & Itinéraire",
    'svc_tourism': "Guide Tourisme",
    'svc_medical': "Centre Médical",
    'svc_restaurants': "Restaurants",
    'svc_shop': "AFCON Shop",
    'svc_rules': "Règles du Tournoi",
    'svc_visa': "Visa & Entrée",
    'svc_customs': "Douane & Bagages",
    'svc_alert': "Alert Info",
    'badge_official': "Officiel",
    'badge_new': "Nouveau",
    'fan_title': "Fan Zone",
    'fan_badge': "Communauté · Fun",
    'fan_join': "Rejoignez les supporters",
    'fan_sub': "Challenges, pronostics, jeux & photos live",
    'fan_predictions': "Pronostics",
    'fan_photos': "Photos des fans",
    'fan_chat': "Chat supporters",
    'nav_home': "Accueil",
    'nav_afcon': "AFCON",
    'nav_translator': "Traducteur",
    'nav_discover': "Découvrir",
    'nav_sos': "SOS",
    'soon': "{name} — bientôt disponible",
    'news_title': "Alert Info & Actualités",
    'news_empty': "Aucune actualité publiée pour le moment",
    'read_min': "{n} min de lecture",
    'ago_now': "À l'instant",
    'ago_min': "Il y a {n} min",
    'ago_h': "Il y a {n} h",
    'ago_d': "Il y a {n} j",
    'about_title': "CAN 2027 — PAMOJA",
    'about_teams': "Équipes",
    'about_hosts': "Pays hôtes",
    'about_stadiums': "Stades",
    'about_text': "Kenya · Tanzanie · Ouganda\n19 juin – 18 juillet 2027\n« Pamoja » signifie « Ensemble » en swahili.",
    'about_btn': "Voir le calendrier complet",
    'pred_title': "Mon pronostic",
    'pred_submit': "Valider mon pronostic",
    'pred_close': "Fermeture des pronostics au coup d'envoi",
    'pred_saved': "Pronostic enregistré. Bonne chance !",
    'pred_none': "Aucun match ouvert aux pronostics pour le moment",
    'pred_error': "Erreur : {e}",
    'guide_rules_sub': "À respecter pour profiter du tournoi",
    'guide_visa_sub': "Vérifiez vos documents avant le départ",
    'guide_customs_sub': "Ce que vous pouvez apporter",
    'guide_disclaimer': "Informations indicatives. Vérifiez toujours les règles officielles CAF et les sites consulaires avant votre départ.",
    'edit_hero': "Modifier les photos du hero banner (admin)",
    'c_kenya': "Kenya",
    'c_tanzania': "Tanzanie",
    'c_uganda': "Ouganda",
    'city_kenya': "Nairobi",
    'city_tanzania': "Dar es Salaam",
    'city_uganda': "Kampala",
  },

  // ───────────────────────── KISWAHILI ─────────────────────────
  'sw': {
    'afcon_title': "AFCON 2027",
    'hosts_line': "Kenya · Tanzania · Uganda",
    'dates': "Juni 19 – Julai 18, 2027",
    'official_caf': "RASMI · CAF",
    'learn_more': "Jifunze zaidi",
    'tagline': "Tumeunganishwa na mpira wa miguu, tumeunganishwa na Afrika",
    'alert_title': "Taarifa za Haraka",
    'official': "RASMI",
    'see_more': "Tazama zaidi",
    'alert_default': "Tiketi za AFCON 2027 zitapatikana kuanzia tarehe 15 Aprili 2027.",
    'sec_match_title': "Mechi ya Leo",
    'sec_match_sub': "Mashindano rasmi ya CAF",
    'calendar_action': "Ratiba",
    'no_program': "Ratiba inaandaliwa",
    'no_program_sub': "Ratiba rasmi itachapishwa na CAF.",
    'see_calendar': "Tazama ratiba",
    'today': "Leo",
    'tomorrow': "Kesho",
    'finished': "Imekwisha",
    'tbc_stadium': "Uwanja utathibitishwa",
    'tbc_team': "Itathibitishwa",
    'view_match': "Tazama mechi",
    'follow_live': "Fuatilia moja kwa moja",
    'services_title': "Huduma Muhimu",
    'services_count': "HUDUMA 12",
    'svc_matches': "Mechi & Ratiba",
    'svc_tickets': "Tiketi",
    'svc_hotels': "Malazi & Hoteli",
    'svc_shuttle': "Usafiri & Njia",
    'svc_tourism': "Mwongozo wa Utalii",
    'svc_medical': "Kituo cha Matibabu",
    'svc_restaurants': "Migahawa",
    'svc_shop': "Duka la AFCON",
    'svc_rules': "Kanuni za Mashindano",
    'svc_visa': "Visa & Kuingia",
    'svc_customs': "Forodha & Mizigo",
    'svc_alert': "Taarifa za Haraka",
    'badge_official': "Rasmi",
    'badge_new': "Mpya",
    'fan_title': "Eneo la Mashabiki",
    'fan_badge': "Jumuiya · Burudani",
    'fan_join': "Jiunge na mashabiki",
    'fan_sub': "Changamoto, utabiri, michezo & picha moja kwa moja",
    'fan_predictions': "Utabiri",
    'fan_photos': "Picha za mashabiki",
    'fan_chat': "Gumzo la mashabiki",
    'nav_home': "Mwanzo",
    'nav_afcon': "AFCON",
    'nav_translator': "Mfasiri",
    'nav_discover': "Gundua",
    'nav_sos': "SOS",
    'soon': "{name} — inakuja hivi karibuni",
    'news_title': "Taarifa & Habari",
    'news_empty': "Hakuna habari iliyochapishwa bado",
    'read_min': "Dakika {n} za kusoma",
    'ago_now': "Sasa hivi",
    'ago_min': "Dakika {n} zilizopita",
    'ago_h': "Saa {n} zilizopita",
    'ago_d': "Siku {n} zilizopita",
    'about_title': "AFCON 2027 — PAMOJA",
    'about_teams': "Timu",
    'about_hosts': "Nchi wenyeji",
    'about_stadiums': "Viwanja",
    'about_text': "Kenya · Tanzania · Uganda\nJuni 19 – Julai 18, 2027\n\"Pamoja\" ni neno la Kiswahili linalomaanisha umoja na ushirikiano.",
    'about_btn': "Tazama ratiba kamili",
    'pred_title': "Utabiri wangu",
    'pred_submit': "Thibitisha utabiri wangu",
    'pred_close': "Utabiri hufungwa mechi inapoanza",
    'pred_saved': "Utabiri umehifadhiwa. Bahati njema!",
    'pred_none': "Hakuna mechi iliyo wazi kwa utabiri kwa sasa",
    'pred_error': "Hitilafu: {e}",
    'guide_rules_sub': "Ya kuzingatia ili kufurahia mashindano",
    'guide_visa_sub': "Angalia hati zako kabla ya kusafiri",
    'guide_customs_sub': "Unachoweza kubeba",
    'guide_disclaimer': "Taarifa elekezi. Daima thibitisha kanuni rasmi za CAF na tovuti za ubalozi kabla ya safari.",
    'edit_hero': "Hariri picha za bango kuu (msimamizi)",
    'c_kenya': "Kenya",
    'c_tanzania': "Tanzania",
    'c_uganda': "Uganda",
    'city_kenya': "Nairobi",
    'city_tanzania': "Dar es Salaam",
    'city_uganda': "Kampala",
  },

  // ───────────────────────── PORTUGUÊS ─────────────────────────
  'pt': {
    'afcon_title': "CAN 2027",
    'hosts_line': "Quénia · Tanzânia · Uganda",
    'dates': "19 de junho – 18 de julho de 2027",
    'official_caf': "OFICIAL · CAF",
    'learn_more': "Saber mais",
    'tagline': "Unidos pelo futebol, unidos pela África",
    'alert_title': "Alerta Info",
    'official': "OFICIAL",
    'see_more': "Ver mais",
    'alert_default': "Os bilhetes da CAN 2027 estarão disponíveis a partir de 15 de abril de 2027.",
    'sec_match_title': "Jogo do Dia",
    'sec_match_sub': "Competição oficial da CAF",
    'calendar_action': "Calendário",
    'no_program': "Programa em publicação",
    'no_program_sub': "O calendário oficial será publicado pela CAF.",
    'see_calendar': "Ver calendário",
    'today': "Hoje",
    'tomorrow': "Amanhã",
    'finished': "Terminado",
    'tbc_stadium': "Estádio por confirmar",
    'tbc_team': "A confirmar",
    'view_match': "Ver jogo",
    'follow_live': "Acompanhar ao vivo",
    'services_title': "Serviços Essenciais",
    'services_count': "12 SERVIÇOS",
    'svc_matches': "Jogos & Calendário",
    'svc_tickets': "Bilheteira",
    'svc_hotels': "Alojamento & Hotéis",
    'svc_shuttle': "Transfer & Itinerário",
    'svc_tourism': "Guia Turístico",
    'svc_medical': "Centro Médico",
    'svc_restaurants': "Restaurantes",
    'svc_shop': "Loja AFCON",
    'svc_rules': "Regras do Torneio",
    'svc_visa': "Visto & Entrada",
    'svc_customs': "Alfândega & Bagagem",
    'svc_alert': "Alerta Info",
    'badge_official': "Oficial",
    'badge_new': "Novo",
    'fan_title': "Fan Zone",
    'fan_badge': "Comunidade · Diversão",
    'fan_join': "Junte-se aos adeptos",
    'fan_sub': "Desafios, palpites, jogos e fotos ao vivo",
    'fan_predictions': "Palpites",
    'fan_photos': "Fotos dos adeptos",
    'fan_chat': "Chat dos adeptos",
    'nav_home': "Início",
    'nav_afcon': "CAN",
    'nav_translator': "Tradutor",
    'nav_discover': "Descobrir",
    'nav_sos': "SOS",
    'soon': "{name} — em breve",
    'news_title': "Alertas & Notícias",
    'news_empty': "Nenhuma notícia publicada de momento",
    'read_min': "{n} min de leitura",
    'ago_now': "Agora mesmo",
    'ago_min': "Há {n} min",
    'ago_h': "Há {n} h",
    'ago_d': "Há {n} d",
    'about_title': "CAN 2027 — PAMOJA",
    'about_teams': "Equipas",
    'about_hosts': "Países anfitriões",
    'about_stadiums': "Estádios",
    'about_text': "Quénia · Tanzânia · Uganda\n19 de junho – 18 de julho de 2027\n\"Pamoja\" significa \"Juntos\" em suaíli.",
    'about_btn': "Ver calendário completo",
    'pred_title': "O meu palpite",
    'pred_submit': "Confirmar o meu palpite",
    'pred_close': "Os palpites fecham no apito inicial",
    'pred_saved': "Palpite registado. Boa sorte!",
    'pred_none': "Nenhum jogo aberto a palpites de momento",
    'pred_error': "Erro: {e}",
    'guide_rules_sub': "A respeitar para aproveitar o torneio",
    'guide_visa_sub': "Verifique os seus documentos antes de partir",
    'guide_customs_sub': "O que pode levar",
    'guide_disclaimer': "Informação indicativa. Verifique sempre as regras oficiais da CAF e os sites consulares antes de viajar.",
    'edit_hero': "Editar as fotos do banner (admin)",
    'c_kenya': "Quénia",
    'c_tanzania': "Tanzânia",
    'c_uganda': "Uganda",
    'city_kenya': "Nairobi",
    'city_tanzania': "Dar es Salaam",
    'city_uganda': "Kampala",
  },

  // ───────────────────────── العربية ─────────────────────────
  'ar': {
    'afcon_title': "كأس إفريقيا 2027",
    'hosts_line': "كينيا · تنزانيا · أوغندا",
    'dates': "19 يونيو – 18 يوليو 2027",
    'official_caf': "رسمي · CAF",
    'learn_more': "اعرف المزيد",
    'tagline': "متحدون بكرة القدم، متحدون من أجل إفريقيا",
    'alert_title': "تنبيه",
    'official': "رسمي",
    'see_more': "عرض المزيد",
    'alert_default': "تذاكر كأس إفريقيا 2027 متاحة ابتداءً من 15 أبريل 2027.",
    'sec_match_title': "مباراة اليوم",
    'sec_match_sub': "مسابقة الاتحاد الإفريقي الرسمية",
    'calendar_action': "الجدول",
    'no_program': "البرنامج قيد النشر",
    'no_program_sub': "سيتم نشر الجدول الرسمي من قِبل الاتحاد الإفريقي.",
    'see_calendar': "عرض الجدول",
    'today': "اليوم",
    'tomorrow': "غدًا",
    'finished': "انتهت",
    'tbc_stadium': "الملعب سيُعلن لاحقًا",
    'tbc_team': "سيُعلن لاحقًا",
    'view_match': "عرض المباراة",
    'follow_live': "تابع مباشرة",
    'services_title': "الخدمات الأساسية",
    'services_count': "12 خدمة",
    'svc_matches': "المباريات والجدول",
    'svc_tickets': "التذاكر",
    'svc_hotels': "الإقامة والفنادق",
    'svc_shuttle': "النقل والمسارات",
    'svc_tourism': "الدليل السياحي",
    'svc_medical': "المركز الطبي",
    'svc_restaurants': "المطاعم",
    'svc_shop': "متجر البطولة",
    'svc_rules': "قوانين البطولة",
    'svc_visa': "التأشيرة والدخول",
    'svc_customs': "الجمارك والأمتعة",
    'svc_alert': "تنبيه",
    'badge_official': "رسمي",
    'badge_new': "جديد",
    'fan_title': "منطقة المشجعين",
    'fan_badge': "مجتمع · متعة",
    'fan_join': "انضم إلى المشجعين",
    'fan_sub': "تحديات وتوقعات وألعاب وصور مباشرة",
    'fan_predictions': "التوقعات",
    'fan_photos': "صور المشجعين",
    'fan_chat': "دردشة المشجعين",
    'nav_home': "الرئيسية",
    'nav_afcon': "البطولة",
    'nav_translator': "المترجم",
    'nav_discover': "اكتشف",
    'nav_sos': "SOS",
    'soon': "{name} — قريبًا",
    'news_title': "التنبيهات والأخبار",
    'news_empty': "لا توجد أخبار منشورة حاليًا",
    'read_min': "{n} دقيقة قراءة",
    'ago_now': "الآن",
    'ago_min': "منذ {n} دقيقة",
    'ago_h': "منذ {n} ساعة",
    'ago_d': "منذ {n} يوم",
    'about_title': "كأس إفريقيا 2027 — PAMOJA",
    'about_teams': "المنتخبات",
    'about_hosts': "الدول المضيفة",
    'about_stadiums': "الملاعب",
    'about_text': "كينيا · تنزانيا · أوغندا\n19 يونيو – 18 يوليو 2027\n«باموجا» تعني «معًا» بالسواحيلية.",
    'about_btn': "عرض الجدول الكامل",
    'pred_title': "توقعي",
    'pred_submit': "تأكيد توقعي",
    'pred_close': "تُغلق التوقعات عند صافرة البداية",
    'pred_saved': "تم حفظ التوقع. بالتوفيق!",
    'pred_none': "لا توجد مباراة مفتوحة للتوقعات حاليًا",
    'pred_error': "خطأ: {e}",
    'guide_rules_sub': "للالتزام بها والاستمتاع بالبطولة",
    'guide_visa_sub': "تحقق من وثائقك قبل السفر",
    'guide_customs_sub': "ما يمكنك إحضاره",
    'guide_disclaimer': "معلومات إرشادية. تحقق دائمًا من القواعد الرسمية للاتحاد الإفريقي ومواقع القنصليات قبل السفر.",
    'edit_hero': "تعديل صور البانر (مسؤول)",
    'c_kenya': "كينيا",
    'c_tanzania': "تنزانيا",
    'c_uganda': "أوغندا",
    'city_kenya': "نيروبي",
    'city_tanzania': "دار السلام",
    'city_uganda': "كمبالا",
  },
};

// ─── Guides : Règles du tournoi · Visa & entrée · Douane & bagages ───
const Map<String, Map<String, List<_Sec>>> _kGuides = {
  'en': {
    'rules': [
      _Sec('Match', [
        '90-minute matches, extra time and penalties in knockout rounds',
        'VAR is used in every match',
        'Substitutions follow current CAF regulations',
      ]),
      _Sec('Fair play & safety', [
        'Respect fans, players and officials',
        'No flares, lasers or drones',
        'No hateful or political banners',
      ]),
      _Sec('Stadium access', [
        'Arrive 2 hours before kick-off',
        'Ticket and photo ID required',
        'Clear bag recommended; security check at the gate',
        'Glass bottles, weapons and sharp objects are prohibited',
      ]),
    ],
    'visa': [
      _Sec('Core documents', [
        'Passport valid 6 months after your return date',
        'Return or onward ticket',
        'Proof of accommodation and match ticket',
        'Travel insurance recommended',
      ]),
      _Sec('Kenya', [
        'eVisa / ETA online at least 3 days before travel',
        'Passport photo and accommodation proof required',
      ]),
      _Sec('Tanzania', [
        'eVisa online or visa depending on nationality',
        'Check the specific requirements for your passport',
      ]),
      _Sec('Uganda', [
        'eVisa online',
        'East Africa Tourist Visa possible for Kenya – Uganda – Rwanda trips',
      ]),
    ],
    'customs': [
      _Sec('Currency', [
        'Declare amounts above USD 10,000 (or equivalent)',
        'Keep your exchange receipts',
      ]),
      _Sec('Allowed luggage', [
        'Clothes, personal items and an amateur camera',
        'Prescription medicine in a reasonable quantity',
      ]),
      _Sec('Prohibited', [
        'Drugs, weapons, counterfeit goods',
        'Undeclared animal or plant products',
        'Dangerous or flammable goods',
      ]),
      _Sec('Tip', [
        'Keep invoices for a possible tax refund',
        'Declare professional equipment on arrival',
      ]),
    ],
  },
  'fr': {
    'rules': [
      _Sec('Match', [
        'Match de 90 minutes, prolongations et tirs au but en phase finale',
        'VAR en place sur tous les matchs',
        'Remplacements selon le règlement CAF en vigueur',
      ]),
      _Sec('Fair-play & sécurité', [
        'Respect des supporters, des joueurs et des officiels',
        'Pas de fumigènes, pas de lasers, pas de drones',
        'Pas de banderoles haineuses ou politiques',
      ]),
      _Sec('Accès au stade', [
        "Arrivée recommandée 2 h avant le coup d'envoi",
        "Billet + pièce d'identité obligatoires",
        "Sac transparent recommandé, contrôle de sécurité à l'entrée",
        'Bouteilles en verre, armes et objets tranchants interdits',
      ]),
    ],
    'visa': [
      _Sec('Documents de base', [
        'Passeport valide 6 mois après la date de retour',
        'Billet retour ou de continuation',
        "Preuve d'hébergement et billet de match",
        'Assurance voyage recommandée',
      ]),
      _Sec('Kenya', [
        'eVisa / ETA à demander en ligne au moins 3 jours avant',
        "Photo d'identité et justificatif d'hébergement requis",
      ]),
      _Sec('Tanzanie', [
        'eVisa en ligne ou visa selon votre nationalité',
        'Vérifiez les conditions spécifiques à votre passeport',
      ]),
      _Sec('Ouganda', [
        'eVisa en ligne',
        "Visa touristique Afrique de l'Est possible pour voyages Kenya – Ouganda – Rwanda",
      ]),
    ],
    'customs': [
      _Sec('Devises', [
        'Déclarez les montants supérieurs à 10 000 USD en équivalent',
        'Conservez les reçus de change',
      ]),
      _Sec('Bagages autorisés', [
        'Vêtements, effets personnels et appareil photo amateur',
        'Médicaments avec ordonnance et en quantité raisonnable',
      ]),
      _Sec('Interdits', [
        'Drogues, armes, contrefaçons',
        'Produits animaux ou végétaux non déclarés',
        'Produits dangereux ou inflammables',
      ]),
      _Sec('Conseil', [
        'Conservez vos factures pour un éventuel remboursement de taxe',
        "Déclarez le matériel professionnel à l'arrivée",
      ]),
    ],
  },
  'sw': {
    'rules': [
      _Sec('Mechi', [
        'Mechi za dakika 90, muda wa nyongeza na penalti katika hatua za mtoano',
        'VAR hutumika katika kila mechi',
        'Mabadiliko ya wachezaji kulingana na kanuni za CAF',
      ]),
      _Sec('Uungwana na usalama', [
        'Waheshimu mashabiki, wachezaji na waamuzi',
        'Hakuna fataki, leza wala ndege zisizo na rubani',
        'Hakuna mabango ya chuki au ya kisiasa',
      ]),
      _Sec('Kuingia uwanjani', [
        'Fika saa 2 kabla ya mchezo kuanza',
        'Tiketi na kitambulisho vinahitajika',
        'Mfuko wa uwazi unapendekezwa; ukaguzi wa usalama mlangoni',
        'Chupa za kioo, silaha na vitu vyenye ncha kali ni marufuku',
      ]),
    ],
    'visa': [
      _Sec('Hati za msingi', [
        'Pasipoti halali miezi 6 baada ya kurudi',
        'Tiketi ya kurudi au ya kuendelea na safari',
        'Uthibitisho wa malazi na tiketi ya mechi',
        'Bima ya safari inapendekezwa',
      ]),
      _Sec('Kenya', [
        'eVisa / ETA mtandaoni angalau siku 3 kabla',
        'Picha ya pasipoti na uthibitisho wa malazi vinahitajika',
      ]),
      _Sec('Tanzania', [
        'eVisa mtandaoni au visa kulingana na uraia',
        'Angalia masharti ya pasipoti yako',
      ]),
      _Sec('Uganda', [
        'eVisa mtandaoni',
        'Visa ya Utalii ya Afrika Mashariki inawezekana kwa safari za Kenya – Uganda – Rwanda',
      ]),
    ],
    'customs': [
      _Sec('Fedha', [
        'Tangaza kiasi kinachozidi USD 10,000 (au sawa na hicho)',
        'Hifadhi risiti za kubadilisha fedha',
      ]),
      _Sec('Mizigo inayoruhusiwa', [
        'Nguo, vitu binafsi na kamera ya kawaida',
        'Dawa zenye cheti cha daktari kwa kiasi cha busara',
      ]),
      _Sec('Vilivyokatazwa', [
        'Dawa za kulevya, silaha, bidhaa bandia',
        'Bidhaa za wanyama au mimea zisizotangazwa',
        'Bidhaa hatari au zinazowaka',
      ]),
      _Sec('Ushauri', [
        'Hifadhi ankara kwa ajili ya marejesho ya kodi',
        'Tangaza vifaa vya kitaaluma ukifika',
      ]),
    ],
  },
  'pt': {
    'rules': [
      _Sec('Jogo', [
        'Jogos de 90 minutos, prolongamento e grandes penalidades na fase final',
        'VAR em todos os jogos',
        'Substituições segundo o regulamento da CAF em vigor',
      ]),
      _Sec('Fair-play e segurança', [
        'Respeite adeptos, jogadores e árbitros',
        'Sem tochas, lasers nem drones',
        'Sem faixas de ódio ou políticas',
      ]),
      _Sec('Acesso ao estádio', [
        'Chegue 2 h antes do pontapé de saída',
        'Bilhete e documento de identificação obrigatórios',
        'Mochila transparente recomendada; controlo de segurança à entrada',
        'Garrafas de vidro, armas e objetos cortantes proibidos',
      ]),
    ],
    'visa': [
      _Sec('Documentos de base', [
        'Passaporte válido 6 meses após a data de regresso',
        'Bilhete de regresso ou de continuação',
        'Comprovativo de alojamento e bilhete do jogo',
        'Seguro de viagem recomendado',
      ]),
      _Sec('Quénia', [
        'eVisa / ETA online pelo menos 3 dias antes',
        'Fotografia e comprovativo de alojamento exigidos',
      ]),
      _Sec('Tanzânia', [
        'eVisa online ou visto consoante a nacionalidade',
        'Verifique as condições específicas do seu passaporte',
      ]),
      _Sec('Uganda', [
        'eVisa online',
        'Visto Turístico da África Oriental possível para viagens Quénia – Uganda – Ruanda',
      ]),
    ],
    'customs': [
      _Sec('Moeda', [
        'Declare montantes acima de 10 000 USD (ou equivalente)',
        'Guarde os recibos de câmbio',
      ]),
      _Sec('Bagagem autorizada', [
        'Roupa, objetos pessoais e máquina fotográfica amadora',
        'Medicamentos com receita em quantidade razoável',
      ]),
      _Sec('Proibido', [
        'Drogas, armas, contrafações',
        'Produtos animais ou vegetais não declarados',
        'Produtos perigosos ou inflamáveis',
      ]),
      _Sec('Dica', [
        'Guarde as faturas para eventual reembolso de impostos',
        'Declare o material profissional à chegada',
      ]),
    ],
  },
  'ar': {
    'rules': [
      _Sec('المباراة', [
        'مباريات من 90 دقيقة مع وقت إضافي وركلات ترجيح في الأدوار الإقصائية',
        'تقنية الفيديو (VAR) في كل المباريات',
        'التبديلات وفق لوائح الاتحاد الإفريقي السارية',
      ]),
      _Sec('اللعب النظيف والأمن', [
        'احترام المشجعين واللاعبين والحكام',
        'ممنوع الشماريخ والليزر والطائرات المسيّرة',
        'ممنوع اللافتات العنصرية أو السياسية',
      ]),
      _Sec('الدخول إلى الملعب', [
        'الوصول قبل ساعتين من انطلاق المباراة',
        'التذكرة وإثبات الهوية إلزاميان',
        'يُفضّل حقيبة شفافة مع تفتيش أمني عند البوابة',
        'يُمنع الزجاج والأسلحة والأدوات الحادة',
      ]),
    ],
    'visa': [
      _Sec('الوثائق الأساسية', [
        'جواز سفر صالح 6 أشهر بعد تاريخ العودة',
        'تذكرة العودة أو المتابعة',
        'إثبات الإقامة وتذكرة المباراة',
        'يُنصح بتأمين السفر',
      ]),
      _Sec('كينيا', [
        'تأشيرة إلكترونية / ETA عبر الإنترنت قبل 3 أيام على الأقل',
        'صورة شخصية وإثبات الإقامة مطلوبان',
      ]),
      _Sec('تنزانيا', [
        'تأشيرة إلكترونية أو تأشيرة حسب الجنسية',
        'تحقق من الشروط الخاصة بجواز سفرك',
      ]),
      _Sec('أوغندا', [
        'تأشيرة إلكترونية عبر الإنترنت',
        'تأشيرة شرق إفريقيا السياحية ممكنة لرحلات كينيا – أوغندا – رواندا',
      ]),
    ],
    'customs': [
      _Sec('العملات', [
        'صرّح بالمبالغ التي تتجاوز 10,000 دولار أمريكي (أو ما يعادلها)',
        'احتفظ بإيصالات الصرف',
      ]),
      _Sec('الأمتعة المسموحة', [
        'الملابس والأغراض الشخصية وكاميرا الهواة',
        'الأدوية بوصفة طبية بكمية معقولة',
      ]),
      _Sec('الممنوعات', [
        'المخدرات والأسلحة والبضائع المقلدة',
        'المنتجات الحيوانية أو النباتية غير المصرّح بها',
        'المواد الخطرة أو القابلة للاشتعال',
      ]),
      _Sec('نصيحة', [
        'احتفظ بالفواتير لاسترداد الضريبة عند الإمكان',
        'صرّح بالمعدات المهنية عند الوصول',
      ]),
    ],
  },
};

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

  // ✅ FIX : le service « Matchs & Calendrier » ouvre désormais le Hub complet
  //          AfconMatchesPage (Matchs · Calendrier · Groupes · Tableau ·
  //          Buteurs · Stats) au lieu de MatchSchedulePage.
  //          Le reste (header Calendrier, HostsStrip, nav AFCON, fallback
  //          match card) conserve MatchSchedulePage → design intact.
  void _openMatchesHub() => _push(const AfconMatchesPage());

  void _openNews(AfconNews news) => _push(AfconNewsDetailPage(news: news));

  void _comingSoon(String name) {
    final l = _L.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l.t('soon', args: {'name': name}))),
    );
  }

  void _openSos() {
    final cb = widget.onOpenSos;
    if (cb != null) {
      cb();
    } else {
      _comingSoon(_L.of(context).t('nav_sos'));
    }
  }

  void _openMedical() {
    final cb = widget.onOpenSos;
    if (cb != null) {
      cb();
    } else {
      _comingSoon(_L.of(context).t('svc_medical'));
    }
  }

  void _openTranslator() {
    HapticFeedback.selectionClick();
    final cb = widget.onOpenTranslator;
    if (cb != null) {
      cb();
    } else {
      _comingSoon(_L.of(context).t('nav_translator'));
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
    final l = _L.of(context);
    final state = ref.watch(afconNotifierProvider);
    final unread = ref.watch(afconNewsUnreadCountProvider);
    final breaking = ref.watch(afconBreakingNewsProvider);
    final match = _pickMatchOfDay(state);

    return Directionality(
      textDirection: l.isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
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
                    _buildAppBar(unread, l),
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
                              title: l.t('sec_match_title'),
                              subtitle: l.t('sec_match_sub'),
                              actionLabel: l.t('calendar_action'),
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
                              // ✅ FIX : le bouton « Matchs & Calendrier »
                              //          ouvre AfconMatchesPage (Hub complet).
                              onMatchs: _openMatchesHub,
                              onNavette: () => _push(const StadiumMapPage()),
                              onMedical: _openMedical,
                              onAlertInfo: _showNewsSheet,
                              onTickets: () =>
                                  _comingSoon(l.t('svc_tickets')),
                              onRules: () => _showGuide(_GuideType.rules),
                              onVisa: () => _showGuide(_GuideType.visa),
                              onCustoms: () => _showGuide(_GuideType.customs),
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
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🎨 HEADER BLANC VERRE DÉPOLI
  // ═════════════════════════════════════════════════════════════════════

  SliverAppBar _buildAppBar(int unread, _L l) {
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l.t('afcon_title'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _kText,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    letterSpacing: 0.3,
                  ),
                ),
                Text(
                  l.t('hosts_line'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _kGreen,
                    fontWeight: FontWeight.w700,
                    fontSize: 9,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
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
                    child: Row(
                      children: [
                        const Icon(Icons.campaign_rounded,
                            color: _kGreen, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          l.t('news_title'),
                          style: const TextStyle(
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
                        ? Center(
                            child: Text(
                              l.t('news_empty'),
                              style: const TextStyle(
                                  color: _kMuted, fontSize: 12),
                            ),
                          )
                        : ListView.separated(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 16),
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
                                  '${l.relativeTime(n.publishedAt)} · '
                                  '${l.t('read_min', args: {
                                        'n': '${n.readingTimeMinutes}'
                                      })}',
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
        );
      },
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
      builder: (sheetContext) {
        final l = _L.of(sheetContext);
        return _SheetShell(
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SheetHandle(),
                  Text(
                    l.t('about_title'),
                    style: const TextStyle(
                      color: _kText,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    l.t('tagline'),
                    style: const TextStyle(
                      color: _kGreen,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _AboutStat(
                          value: teams,
                          label: l.t('about_teams'),
                          color: _kGreen),
                      _AboutStat(
                          value: '3',
                          label: l.t('about_hosts'),
                          color: _kRed),
                      _AboutStat(
                          value: stadiums,
                          label: l.t('about_stadiums'),
                          color: _kOrange),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l.t('about_text'),
                    style: const TextStyle(
                        color: _kMuted, fontSize: 11.5, height: 1.6),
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
                      label: Text(
                        l.t('about_btn'),
                        style: const TextStyle(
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
        );
      },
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
        SnackBar(content: Text(_L.of(context).t('pred_none'))),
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

/// Coque blanche verre dépoli des bottom sheets (suit le sens RTL pour l'arabe).
class _SheetShell extends StatelessWidget {
  final Widget child;
  final double? heightFactor;
  const _SheetShell({required this.child, this.heightFactor});

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final rtl = _L.of(context).isRtl;
    return Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            height: heightFactor != null ? h * heightFactor! : null,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.95),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(26)),
              border: const Border(top: BorderSide(color: _kLine)),
            ),
            child: child,
          ),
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
    final l = _L.of(context);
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
              PositionedDirectional(
                top: 12,
                start: 12,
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
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.verified_rounded,
                              color: _kGreen, size: 12),
                          const SizedBox(width: 4),
                          Text(
                            l.t('official_caf'),
                            style: const TextStyle(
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
                PositionedDirectional(
                  top: 10,
                  end: 10,
                  child: Semantics(
                    button: true,
                    label: l.t('edit_hero'),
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
              PositionedDirectional(
                end: 12,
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
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l.t('learn_more'),
                          style: const TextStyle(
                            color: _kGreenDeep,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Icon(
                          l.isRtl
                              ? Icons.chevron_left_rounded
                              : Icons.chevron_right_rounded,
                          color: _kGreenDeep,
                          size: 15,
                        ),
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
    return PositionedDirectional(
      start: 16,
      end: 150,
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
    final l = _L.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (contain) ...[
          Transform.scale(
            scale: 1.12,
            // ImageFiltered est un WIDGET Flutter (pas dans dart:ui)
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 26, sigmaY: 26),
              child: _img(BoxFit.cover),
            ),
          ),
          _img(BoxFit.contain),
        ] else
          _img(BoxFit.cover),
        const _SlideShade(),
        _SlideText(
          title: 'AFCON 2027 · PAMOJA',
          subtitle: l.t('tagline'),
        ),
      ],
    );
  }
}

class _DefaultSlide extends StatelessWidget {
  final int index;
  const _DefaultSlide({required this.index});

  static const _countries = <AfconCountry>[
    AfconCountry.kenya,
    AfconCountry.tanzania,
    AfconCountry.uganda,
  ];

  @override
  Widget build(BuildContext context) {
    final l = _L.of(context);
    final i = index % 3;
    final c = _countries[i];
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: _FlagArtPainter(i)),
        const _SlideShade(),
        _SlideText(
          title: 'AFCON 2027 PAMOJA',
          subtitle: '${l.city(c)} · ${l.country(c)}\n${l.t('dates')}',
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

  @override
  Widget build(BuildContext context) {
    final l = _L.of(context);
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
                      l.country(e.key),
                      style: const TextStyle(
                        color: _kText,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      l.city(e.key),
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
    final l = _L.of(context);
    final message = news?.sanitizedTitle ?? l.t('alert_default');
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
                    Flexible(
                      child: Text(
                        l.t('alert_title'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _kText,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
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
                      child: Text(
                        l.t('official'),
                        style: const TextStyle(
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
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                child: Row(
                  children: [
                    Text(
                      l.t('see_more'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Icon(
                      l.isRtl
                          ? Icons.chevron_left_rounded
                          : Icons.chevron_right_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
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

  String _dayLabel(_L l, DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    if (day == today) return l.t('today');
    if (day == today.add(const Duration(days: 1))) return l.t('tomorrow');
    return l.date('EEE d MMM', d);
  }

  @override
  Widget build(BuildContext context) {
    final l = _L.of(context);

    if (match == null) {
      return SizedBox(
        width: double.infinity,
        child: _Glass(
          child: Column(
            children: [
              const Icon(Icons.event_available_rounded, color: _kGreen, size: 30),
              const SizedBox(height: 8),
              Text(
                l.t('no_program'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _kText,
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                l.t('no_program_sub'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: _kFaint, fontSize: 10.5),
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
                child: Text(l.t('see_calendar')),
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
        : l.t('tbc_stadium');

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
                      '${l.t('afcon_title')} · ${m.stage.label.toUpperCase()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
                        Text(
                          l.t('finished'),
                          style: const TextStyle(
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
                      '${_dayLabel(l, m.scheduledAt)} · $time '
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
                              isFinished
                                  ? l.t('view_match')
                                  : l.t('follow_live'),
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
    final l = _L.of(context);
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
          team?.name ?? l.t('tbc_team'),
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
// 🧩 SERVICES ESSENTIELS — 12 services, grille 4 × 3, SANS cadre carré
// ═══════════════════════════════════════════════════════════════════════════

class _Service {
  final IconData icon;
  final Color color;
  final String title;
  final VoidCallback onTap;
  final String? badge;
  const _Service(
    this.icon,
    this.color,
    this.title,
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
  final VoidCallback onRules;
  final VoidCallback onVisa;
  final VoidCallback onCustoms;
  final void Function(String) comingSoon;
  const _ServicesPanel({
    required this.onMatchs,
    required this.onNavette,
    required this.onMedical,
    required this.onAlertInfo,
    required this.onTickets,
    required this.onRules,
    required this.onVisa,
    required this.onCustoms,
    required this.comingSoon,
  });

  @override
  Widget build(BuildContext context) {
    final l = _L.of(context);
    final services = <_Service>[
      _Service(Icons.sports_soccer_rounded, _kGreen, l.t('svc_matches'), onMatchs),
      _Service(Icons.confirmation_number_rounded, _kRed, l.t('svc_tickets'),
          onTickets,
          badge: l.t('badge_official')),
      _Service(Icons.apartment_rounded, _kCyan, l.t('svc_hotels'),
          () => comingSoon(l.t('svc_hotels'))),
      _Service(Icons.directions_bus_rounded, _kOrange, l.t('svc_shuttle'),
          onNavette),
      _Service(Icons.park_rounded, _kLime, l.t('svc_tourism'),
          () => comingSoon(l.t('svc_tourism'))),
      _Service(Icons.medical_services_rounded, _kRed, l.t('svc_medical'),
          onMedical),
      _Service(Icons.restaurant_rounded, _kOrange, l.t('svc_restaurants'),
          () => comingSoon(l.t('svc_restaurants'))),
      _Service(Icons.shopping_bag_rounded, _kGreen, l.t('svc_shop'),
          () => comingSoon(l.t('svc_shop'))),
      _Service(Icons.gavel_rounded, _kGreen, l.t('svc_rules'), onRules,
          badge: l.t('badge_new')),
      _Service(Icons.travel_explore_rounded, _kCyan, l.t('svc_visa'), onVisa,
          badge: l.t('badge_new')),
      _Service(Icons.luggage_rounded, _kOrange, l.t('svc_customs'), onCustoms,
          badge: l.t('badge_new')),
      _Service(Icons.campaign_rounded, _kRed, l.t('svc_alert'), onAlertInfo),
    ];

    return _Glass(
      radius: 24,
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                const Icon(Icons.grid_view_rounded, color: _kGreen, size: 17),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    l.t('services_title'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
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
                  child: Text(
                    l.t('services_count'),
                    style: const TextStyle(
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
            crossAxisCount: 4, // 4 colonnes × 3 lignes = 12 services
            mainAxisSpacing: 10,
            crossAxisSpacing: 2,
            childAspectRatio: 0.92,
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
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [c.withOpacity(0.10), c.withOpacity(0.22)],
                  ),
                  border: Border.all(color: c.withOpacity(0.28)),
                ),
                child: Icon(service.icon, color: c, size: 21),
              ),
              if (service.badge != null)
                PositionedDirectional(
                  top: -5,
                  end: -9,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: _kYellow,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      service.badge!,
                      style: const TextStyle(
                        color: _kGreenDeep,
                        fontSize: 6.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
            ],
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
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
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
    final l = _L.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () => comingSoon(l.t('fan_title')),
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
                Flexible(
                  child: Text(
                    l.t('fan_title'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _kText,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: _kYellow,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      l.t('fan_badge'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _kGreenDeep,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                Icon(
                  l.isRtl
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                  color: _kMuted,
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              l.t('fan_join'),
              style: const TextStyle(
                color: _kText,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              l.t('fan_sub'),
              style: const TextStyle(color: _kMuted, fontSize: 10.5),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _FanChip(
                  icon: Icons.emoji_events_rounded,
                  label: l.t('fan_predictions'),
                  onTap: onPronostics,
                ),
                _FanChip(
                  icon: Icons.photo_camera_rounded,
                  label: l.t('fan_photos'),
                  onTap: () => comingSoon(l.t('fan_photos')),
                ),
                _FanChip(
                  icon: Icons.chat_bubble_rounded,
                  label: l.t('fan_chat'),
                  onTap: () => comingSoon(l.t('fan_chat')),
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
    final l = _L.of(context);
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
                    label: l.t('nav_home'),
                    color: _kGreen,
                    onTap: onHome,
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    icon: Icons.emoji_events_rounded,
                    label: l.t('nav_afcon'),
                    color: _kMuted,
                    onTap: onAfcon,
                  ),
                ),
                Expanded(
                  child: _NavCenter(
                    label: l.t('nav_translator'),
                    onTap: onTranslator,
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    icon: Icons.location_on_rounded,
                    label: l.t('nav_discover'),
                    color: _kMuted,
                    onTap: onDiscover,
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    icon: Icons.notifications_active_rounded,
                    label: l.t('nav_sos'),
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
  final String label;
  final VoidCallback onTap;
  const _NavCenter({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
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
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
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
    final l = _L.of(context);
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
        SnackBar(content: Text(l.t('pred_saved'))),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      messenger.showSnackBar(
        SnackBar(content: Text(l.t('pred_error', args: {'e': '$e'}))),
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
    final l = _L.of(context);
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
                children: [
                  const Icon(Icons.emoji_events_rounded,
                      color: _kGreen, size: 18),
                  const SizedBox(width: 6),
                  Text(
                    l.t('pred_title'),
                    style: const TextStyle(
                      color: _kText,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                l.date('EEE d MMM · HH:mm', widget.match.scheduledAt),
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
                      : Text(
                          l.t('pred_submit'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l.t('pred_close'),
                style: const TextStyle(color: _kFaint, fontSize: 9.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🛂 SHEET GUIDE — RÈGLES / VISA / DOUANE (5 langues)
// ═══════════════════════════════════════════════════════════════════════════

class _GuideSheet extends StatelessWidget {
  final _GuideType type;
  const _GuideSheet({required this.type});

  String _title(_L l) {
    switch (type) {
      case _GuideType.rules:
        return l.t('svc_rules');
      case _GuideType.visa:
        return l.t('svc_visa');
      case _GuideType.customs:
        return l.t('svc_customs');
    }
  }

  String _subtitle(_L l) {
    switch (type) {
      case _GuideType.rules:
        return l.t('guide_rules_sub');
      case _GuideType.visa:
        return l.t('guide_visa_sub');
      case _GuideType.customs:
        return l.t('guide_customs_sub');
    }
  }

  IconData get _icon {
    switch (type) {
      case _GuideType.rules:
        return Icons.gavel_rounded;
      case _GuideType.visa:
        return Icons.travel_explore_rounded;
      case _GuideType.customs:
        return Icons.luggage_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = _L.of(context);
    final sections = l.guide(type);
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
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _kGreen.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: _kGreen.withOpacity(0.30)),
                  ),
                  child: Icon(_icon, color: _kGreen, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _title(l),
                        style: const TextStyle(
                          color: _kText,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        _subtitle(l),
                        style: const TextStyle(color: _kFaint, fontSize: 10.5),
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
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
              children: [
                for (final section in sections) ...[
                  Text(
                    section.title,
                    style: const TextStyle(
                      color: _kGreen,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 7),
                  for (final item in section.items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            margin: const EdgeInsets.only(top: 5),
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: _kYellow,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              item,
                              style: const TextStyle(
                                color: _kMuted,
                                fontSize: 11.5,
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
                  radius: 14,
                  padding: const EdgeInsets.all(11),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded,
                          color: _kGreen, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l.t('guide_disclaimer'),
                          style: const TextStyle(
                            color: _kMuted,
                            fontSize: 10,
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
        margin: const EdgeInsetsDirectional.only(end: 6),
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
              textAlign: TextAlign.center,
              style: const TextStyle(color: _kMuted, fontSize: 9.5),
            ),
          ],
        ),
      ),
    );
  }
}
