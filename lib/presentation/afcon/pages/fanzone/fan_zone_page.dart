// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/fanzone/fan_zone_page.dart
// 🎉 FAN ZONE CAN 2027 — design officiel CLAIR (charte afcon_home_page)
// ─ 5 onglets hauts : Accueil · Par Pays · Pronostics · Votes · Événements
// ─ PAS de barre du bas · création (sondage/pronostic/challenge/événement/zone)
//   = ADMIN ONLY (boutons masqués si !isAdmin) · users : post/like/comment/vote
// ─ ZÉRO MOCK : état vide réel tant que l'admin n'a rien publié
// ─ 5 langues (EN·FR·SW·PT·AR) + RTL arabe · verre dépoli blanc · zéro noir
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../models/fanzone_models.dart';
import '../../providers/fanzone_provider.dart';
import '../../widgets/fanzone_post_card.dart';

// ─── Charte officielle CAN 2027 (identique home) ───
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

// ═══════════════════════════════════════════════════════════════════════════
// 🌍 TRADUCTIONS FAN ZONE (5 langues · repli EN)
// ═══════════════════════════════════════════════════════════════════════════

class _FL {
  final String code;
  const _FL._(this.code);
  static const _supported = {'en', 'fr', 'sw', 'pt', 'ar'};
  factory _FL.of(BuildContext c) {
    final loc = Localizations.localeOf(c);
    return _FL._(_supported.contains(loc.languageCode) ? loc.languageCode : 'en');
  }
  bool get isRtl => code == 'ar';
  String t(String key, {Map<String, String> args = const {}}) {
    var v = _kFStrings[code]?[key] ?? _kFStrings['en']?[key] ?? key;
    args.forEach((k, val) => v = v.replaceAll('{$k}', val));
    return v;
  }
  String relative(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return t('ago_now');
    if (diff.inMinutes < 60) return t('ago_min', args: {'n': '${diff.inMinutes}'});
    if (diff.inHours < 24) return t('ago_h', args: {'n': '${diff.inHours}'});
    return t('ago_d', args: {'n': '${diff.inDays}'});
  }
}

const Map<String, Map<String, String>> _kFStrings = {
  'en': {
    'title': 'Fan Zone',
    'hosts_line': 'Kenya · Tanzania · Uganda',
    'hero_title': 'Live AFCON 2027 together!',
    'hero_sub': 'Share, vote, predict and cheer with the whole African community.',
    'hero_cta': 'Join the community',
    'tab_home': 'Home',
    'tab_countries': 'By country',
    'tab_predictions': 'Predictions',
    'tab_votes': 'Votes',
    'tab_events': 'Events',
    'composer_hint': 'What\'s up in the Fan Zone?…',
    'btn_photo': 'Photo',
    'btn_video': 'Video',
    'btn_poll': 'Poll',
    'btn_prediction': 'Prediction',
    'btn_challenge': 'Challenge',
    'btn_event': 'Event',
    'btn_publish': 'Publish',
    'posting': 'Publishing…',
    'need_login': 'Sign in to post',
    'empty_feed': 'No posts yet',
    'empty_feed_sub': 'Be the first supporter to share!',
    'match_day_title': 'Match of the day',
    'no_match': 'No match scheduled yet',
    'leaderboard_title': 'Fan ranking',
    'top3': 'Top 3',
    'stories_title': 'Fan stories',
    'express_poll_title': 'Express poll',
    'vote_now': 'Vote',
    'voted': 'Voted',
    'total_votes': '{n} votes',
    'ends_in': 'Ends in {t}',
    'countries_title': 'Qualified countries',
    'countries_empty': 'Waiting for qualification',
    'countries_empty_sub': 'Country fan zones are opened by the organisation once all teams are qualified.',
    'predictions_title': 'Predictions',
    'predictions_empty': 'No prediction published',
    'predictions_empty_sub': 'The organisation will open predictions before each match.',
    'votes_title': 'Polls & challenges',
    'polls_empty': 'No poll running',
    'challenges_title': 'Supporter challenges',
    'challenges_empty': 'No challenge running',
    'participate': 'Take part',
    'participated': 'Joined',
    'events_title': 'Events',
    'events_empty': 'No event published',
    'register': 'Register',
    'registered': 'Registered',
    'full': 'Full',
    'spots_left': '{n} spots left',
    'activities_title': 'More activities',
    'act_quiz': 'AFCON quiz',
    'act_challenges': 'Challenges',
    'act_gallery': 'Gallery',
    'act_videos': 'Short videos',
    'act_events': 'Upcoming events',
    'act_chat': 'Chat',
    'upcoming_title': 'Don\'t miss',
    'admin_create': 'Create (admin)',
    'admin_only': 'Admin only',
    'official_badge': 'OFFICIAL',
    'ago_now': 'Just now',
    'ago_min': '{n} min ago',
    'ago_h': '{n} h ago',
    'ago_d': '{n} d ago',
    'publish_success': 'Post published!',
    'vote_success': 'Vote recorded!',
    'reg_success': 'Registration confirmed!',
    'part_success': 'You joined the challenge!',
    'error_generic': 'Something went wrong',
    'refresh': 'Refresh',
    'close': 'Close',
    'save': 'Save',
    'cancel': 'Cancel',
    'f_question': 'Question',
    'f_options': 'Options (one per line)',
    'f_ends': 'Ends at (optional)',
    'f_title': 'Title',
    'f_home': 'Home team',
    'f_away': 'Away team',
    'f_scores': 'Score options (one per line)',
    'f_desc': 'Description',
    'f_location': 'Location',
    'f_start': 'Starts at',
    'f_capacity': 'Capacity (optional)',
    'f_rules': 'Rules (one per line)',
    'f_prize': 'Prize (optional)',
    'f_iso': 'Country ISO2',
    'f_name': 'Name',
    'f_flag': 'Flag emoji',
    'f_qualified': 'Qualified (zone open)',
    'f_accent': 'Accent hex (optional)',
  },
  'fr': {
    'title': 'Fan Zone',
    'hosts_line': 'Kenya · Tanzanie · Ouganda',
    'hero_title': 'Vivez la CAN 2027 ensemble !',
    'hero_sub': 'Partagez, votez, pronostiquez et vibrez avec toute la communauté africaine.',
    'hero_cta': 'Rejoindre la communauté',
    'tab_home': 'Accueil',
    'tab_countries': 'Par Pays',
    'tab_predictions': 'Pronostics',
    'tab_votes': 'Votes',
    'tab_events': 'Événements',
    'composer_hint': 'Quoi de neuf dans la Fan Zone ?…',
    'btn_photo': 'Photo',
    'btn_video': 'Vidéo',
    'btn_poll': 'Sondage',
    'btn_prediction': 'Pronostic',
    'btn_challenge': 'Défi',
    'btn_event': 'Événement',
    'btn_publish': 'Publier',
    'posting': 'Publication…',
    'need_login': 'Connectez-vous pour publier',
    'empty_feed': 'Aucun post pour le moment',
    'empty_feed_sub': 'Soyez le premier supporter à partager !',
    'match_day_title': 'Match du jour',
    'no_match': 'Aucun match programmé',
    'leaderboard_title': 'Classement Fan Zone',
    'top3': 'Top 3',
    'stories_title': 'Stories Fan Zone',
    'express_poll_title': 'Sondage express',
    'vote_now': 'Voter',
    'voted': 'Voté',
    'total_votes': '{n} votes',
    'ends_in': 'Finit dans {t}',
    'countries_title': 'Pays qualifiés',
    'countries_empty': 'En attente de qualification',
    'countries_empty_sub': 'Les zones pays sont ouvertes par l\'organisation une fois toutes les équipes qualifiées.',
    'predictions_title': 'Pronostics',
    'predictions_empty': 'Aucun pronostic publié',
    'predictions_empty_sub': 'L\'organisation ouvrira les pronostics avant chaque match.',
    'votes_title': 'Sondages & défis',
    'polls_empty': 'Aucun sondage en cours',
    'challenges_title': 'Défis supporters',
    'challenges_empty': 'Aucun défi en cours',
    'participate': 'Participer',
    'participated': 'Inscrit',
    'events_title': 'Événements',
    'events_empty': 'Aucun événement publié',
    'register': 'S\'inscrire',
    'registered': 'Inscrit',
    'full': 'Complet',
    'spots_left': '{n} places restantes',
    'activities_title': 'Autres activités',
    'act_quiz': 'Quiz CAN',
    'act_challenges': 'Défis supporters',
    'act_gallery': 'Galerie',
    'act_videos': 'Vidéos courtes',
    'act_events': 'Événements à venir',
    'act_chat': 'Discussion',
    'upcoming_title': 'À ne pas manquer',
    'admin_create': 'Créer (admin)',
    'admin_only': 'Admin uniquement',
    'official_badge': 'OFFICIEL',
    'ago_now': 'À l\'instant',
    'ago_min': 'Il y a {n} min',
    'ago_h': 'Il y a {n} h',
    'ago_d': 'Il y a {n} j',
    'publish_success': 'Post publié !',
    'vote_success': 'Vote enregistré !',
    'reg_success': 'Inscription confirmée !',
    'part_success': 'Vous avez rejoint le défi !',
    'error_generic': 'Une erreur est survenue',
    'refresh': 'Rafraîchir',
    'close': 'Fermer',
    'save': 'Enregistrer',
    'cancel': 'Annuler',
    'f_question': 'Question',
    'f_options': 'Options (une par ligne)',
    'f_ends': 'Fin (optionnel)',
    'f_title': 'Titre',
    'f_home': 'Équipe domicile',
    'f_away': 'Équipe extérieur',
    'f_scores': 'Options de score (une par ligne)',
    'f_desc': 'Description',
    'f_location': 'Lieu',
    'f_start': 'Début',
    'f_capacity': 'Capacité (optionnel)',
    'f_rules': 'Règles (une par ligne)',
    'f_prize': 'Lot (optionnel)',
    'f_iso': 'Pays ISO2',
    'f_name': 'Nom',
    'f_flag': 'Drapeau (emoji)',
    'f_qualified': 'Qualifié (zone ouverte)',
    'f_accent': 'Couleur hex (optionnel)',
  },
  'sw': {
    'title': 'Eneo la Mashabiki',
    'hosts_line': 'Kenya · Tanzania · Uganda',
    'hero_title': 'Ishiri AFCON 2027 pamoja!',
    'hero_sub': 'Shiriki, piga kura, tabiri na furahia na jumuiya ya Afrika.',
    'hero_cta': 'Jiunge na jumuiya',
    'tab_home': 'Mwanzo',
    'tab_countries': 'Kwa nchi',
    'tab_predictions': 'Utabiri',
    'tab_votes': 'Kura',
    'tab_events': 'Matukio',
    'composer_hint': 'Nini kipya kwenye Eneo la Mashabiki?…',
    'btn_photo': 'Picha',
    'btn_video': 'Video',
    'btn_poll': 'Kura',
    'btn_prediction': 'Utabiri',
    'btn_challenge': 'Changamoto',
    'btn_event': 'Tkio',
    'btn_publish': 'Chapisha',
    'posting': 'Inachapisha…',
    'need_login': 'Ingia ili kuchapisha',
    'empty_feed': 'Hakuna machapisho bado',
    'empty_feed_sub': 'Kuwa mashabiki wa kwanza kushiriki!',
    'match_day_title': 'Mechi ya leo',
    'no_match': 'Hakuna mechi iliyoratibiwa',
    'leaderboard_title': 'Udaraja wa mashabiki',
    'top3': 'Bora 3',
    'stories_title': 'Hadithi za mashabiki',
    'express_poll_title': 'Kura ya haraka',
    'vote_now': 'Piga kura',
    'voted': 'Umepiga kura',
    'total_votes': 'Kura {n}',
    'ends_in': 'Inaisha baada ya {t}',
    'countries_title': 'Nchi zilizofuzu',
    'countries_empty': 'Inasubiri ufuzu',
    'countries_empty_sub': 'Maeneo ya nchi yanafunguliwa na shirika baada ya timu zote kufuzu.',
    'predictions_title': 'Utabiri',
    'predictions_empty': 'Hakuna utabiri uliochapishwa',
    'predictions_empty_sub': 'Shirika litafungua utabiri kabla ya kila mechi.',
    'votes_title': 'Kura na changamoto',
    'polls_empty': 'Hakuna kura inayoendelea',
    'challenges_title': 'Changamoto za mashabiki',
    'challenges_empty': 'Hakuna changamoto inayoendelea',
    'participate': 'Shiriki',
    'participated': 'Umejiunga',
    'events_title': 'Matukio',
    'events_empty': 'Hakuna tukio lililochapishwa',
    'register': 'Jiandikishe',
    'registered': 'Umejiandikisha',
    'full': 'Imejaa',
    'spots_left': 'Nafasi {n} zimebaki',
    'activities_title': 'Shughuli zaidi',
    'act_quiz': 'Maskini AFCON',
    'act_challenges': 'Changamoto',
    'act_gallery': 'Jumba la picha',
    'act_videos': 'Video fupi',
    'act_events': 'Matukio yajayo',
    'act_chat': 'Gumzo',
    'upcoming_title': 'Usikose',
    'admin_create': 'Unda (msimamizi)',
    'admin_only': 'Msimamizi pekee',
    'official_badge': 'RASMI',
    'ago_now': 'Sasa hivi',
    'ago_min': 'Dakika {n} zilizopita',
    'ago_h': 'Saa {n} zilizopita',
    'ago_d': 'Siku {n} zilizopita',
    'publish_success': 'Chapisho limetumwa!',
    'vote_success': 'Kura imehifadhiwa!',
    'reg_success': 'Usajili umethibitishwa!',
    'part_success': 'Umejiunga na changamoto!',
    'error_generic': 'Hitilafu imetokea',
    'refresh': 'Onyesha upya',
    'close': 'Funga',
    'save': 'Hifadhi',
    'cancel': 'Ghairi',
    'f_question': 'Swali',
    'f_options': 'Chaguo (moja kwa mstari)',
    'f_ends': 'Inaisha (si lazima)',
    'f_title': 'Kichwa',
    'f_home': 'Timu ya nyumbani',
    'f_away': 'Timu ya ugenini',
    'f_scores': 'Chaguo za matokeo (moja kwa mstari)',
    'f_desc': 'Maelezo',
    'f_location': 'Mahali',
    'f_start': 'Huanza',
    'f_capacity': 'Uwezo (si lazima)',
    'f_rules': 'Kanuni (moja kwa mstari)',
    'f_prize': 'Tuzo (si lazima)',
    'f_iso': 'Nchi ISO2',
    'f_name': 'Jina',
    'f_flag': 'Bendera (emoji)',
    'f_qualified': 'Imefuzu (eneo wazi)',
    'f_accent': 'Rangi hex (si lazima)',
  },
  'pt': {
    'title': 'Fan Zone',
    'hosts_line': 'Quénia · Tanzânia · Uganda',
    'hero_title': 'Viva a CAN 2027 juntos!',
    'hero_sub': 'Partilhe, vote, prognostique e vibre com toda a comunidade africana.',
    'hero_cta': 'Junte-se à comunidade',
    'tab_home': 'Início',
    'tab_countries': 'Por país',
    'tab_predictions': 'Prognósticos',
    'tab_votes': 'Votos',
    'tab_events': 'Eventos',
    'composer_hint': 'O que há de novo na Fan Zone?…',
    'btn_photo': 'Foto',
    'btn_video': 'Vídeo',
    'btn_poll': 'Sondagem',
    'btn_prediction': 'Prognóstico',
    'btn_challenge': 'Desafio',
    'btn_event': 'Evento',
    'btn_publish': 'Publicar',
    'posting': 'A publicar…',
    'need_login': 'Inicie sessão para publicar',
    'empty_feed': 'Ainda sem publicações',
    'empty_feed_sub': 'Seja o primeiro adepto a partilhar!',
    'match_day_title': 'Jogo do dia',
    'no_match': 'Ainda sem jogo agendado',
    'leaderboard_title': 'Ranking de adeptos',
    'top3': 'Top 3',
    'stories_title': 'Stories de adeptos',
    'express_poll_title': 'Sondagem expressa',
    'vote_now': 'Votar',
    'voted': 'Votado',
    'total_votes': '{n} votos',
    'ends_in': 'Termina em {t}',
    'countries_title': 'Países qualificados',
    'countries_empty': 'A aguardar qualificação',
    'countries_empty_sub': 'As zonas por país são abertas pela organização após a qualificação de todas as equipas.',
    'predictions_title': 'Prognósticos',
    'predictions_empty': 'Sem prognósticos publicados',
    'predictions_empty_sub': 'A organização abrirá prognósticos antes de cada jogo.',
    'votes_title': 'Sondagens e desafios',
    'polls_empty': 'Sem sondagem em curso',
    'challenges_title': 'Desafios de adeptos',
    'challenges_empty': 'Sem desafio em curso',
    'participate': 'Participar',
    'participated': 'Inscrito',
    'events_title': 'Eventos',
    'events_empty': 'Sem eventos publicados',
    'register': 'Inscrever',
    'registered': 'Inscrito',
    'full': 'Lotado',
    'spots_left': '{n} vagas restantes',
    'activities_title': 'Mais atividades',
    'act_quiz': 'Quiz CAN',
    'act_challenges': 'Desafios',
    'act_gallery': 'Galeria',
    'act_videos': 'Vídeos curtos',
    'act_events': 'Próximos eventos',
    'act_chat': 'Chat',
    'upcoming_title': 'Não perca',
    'admin_create': 'Criar (admin)',
    'admin_only': 'Apenas admin',
    'official_badge': 'OFICIAL',
    'ago_now': 'Agora mesmo',
    'ago_min': 'Há {n} min',
    'ago_h': 'Há {n} h',
    'ago_d': 'Há {n} d',
    'publish_success': 'Publicação feita!',
    'vote_success': 'Voto registado!',
    'reg_success': 'Inscrição confirmada!',
    'part_success': 'Entrou no desafio!',
    'error_generic': 'Ocorreu um erro',
    'refresh': 'Atualizar',
    'close': 'Fechar',
    'save': 'Guardar',
    'cancel': 'Cancelar',
    'f_question': 'Pergunta',
    'f_options': 'Opções (uma por linha)',
    'f_ends': 'Termina (opcional)',
    'f_title': 'Título',
    'f_home': 'Equipa casa',
    'f_away': 'Equipa fora',
    'f_scores': 'Opções de resultado (uma por linha)',
    'f_desc': 'Descrição',
    'f_location': 'Local',
    'f_start': 'Início',
    'f_capacity': 'Lotação (opcional)',
    'f_rules': 'Regras (uma por linha)',
    'f_prize': 'Prémio (opcional)',
    'f_iso': 'País ISO2',
    'f_name': 'Nome',
    'f_flag': 'Bandeira (emoji)',
    'f_qualified': 'Qualificado (zona aberta)',
    'f_accent': 'Cor hex (opcional)',
  },
  'ar': {
    'title': 'منطقة المشجعين',
    'hosts_line': 'كينيا · تنزانيا · أوغندا',
    'hero_title': 'عِش كأس إفريقيا 2027 معًا!',
    'hero_sub': 'شارك، صوّت، توقّع وابتهج مع المجتمع الإفريقي بأكمله.',
    'hero_cta': 'انضم إلى المجتمع',
    'tab_home': 'الرئيسية',
    'tab_countries': 'حسب البلد',
    'tab_predictions': 'التوقعات',
    'tab_votes': 'التصويت',
    'tab_events': 'الفعاليات',
    'composer_hint': 'ما الجديد في منطقة المشجعين؟…',
    'btn_photo': 'صورة',
    'btn_video': 'فيديو',
    'btn_poll': 'استطلاع',
    'btn_prediction': 'توقع',
    'btn_challenge': 'تحدي',
    'btn_event': 'فعالية',
    'btn_publish': 'نشر',
    'posting': 'جارٍ النشر…',
    'need_login': 'سجّل الدخول للنشر',
    'empty_feed': 'لا توجد منشورات بعد',
    'empty_feed_sub': 'كن أول مشجع يشارك!',
    'match_day_title': 'مباراة اليوم',
    'no_match': 'لا توجد مباراة مجدولة',
    'leaderboard_title': 'ترتيب المشجعين',
    'top3': 'الأفضل 3',
    'stories_title': 'قصص المشجعين',
    'express_poll_title': 'استطلاع سريع',
    'vote_now': 'صوّت',
    'voted': 'صوّت',
    'total_votes': '{n} صوت',
    'ends_in': 'ينتهي خلال {t}',
    'countries_title': 'البلدان المتأهلة',
    'countries_empty': 'في انتظار التأهل',
    'countries_empty_sub': 'تُفتح مناطق البلدان من قِبل المنظمة بعد تأهل جميع المنتخبات.',
    'predictions_title': 'التوقعات',
    'predictions_empty': 'لا توجد توقعات منشورة',
    'predictions_empty_sub': 'ستفتح المنظمة التوقعات قبل كل مباراة.',
    'votes_title': 'استطلاعات وتحديات',
    'polls_empty': 'لا يوجد استطلاع جارٍ',
    'challenges_title': 'تحديات المشجعين',
    'challenges_empty': 'لا يوجد تحدٍّ جارٍ',
    'participate': 'شارك',
    'participated': 'منضم',
    'events_title': 'الفعاليات',
    'events_empty': 'لا توجد فعاليات منشورة',
    'register': 'سجّل',
    'registered': 'مسجّل',
    'full': 'ممتلئ',
    'spots_left': '{n} مقاعد متبقية',
    'activities_title': 'أنشطة أخرى',
    'act_quiz': 'اختبار البطولة',
    'act_challenges': 'التحديات',
    'act_gallery': 'المعرض',
    'act_videos': 'فيديوهات قصيرة',
    'act_events': 'الفعاليات القادمة',
    'act_chat': 'الدردشة',
    'upcoming_title': 'لا تفوّت',
    'admin_create': 'إنشاء (مسؤول)',
    'admin_only': 'للمسؤول فقط',
    'official_badge': 'رسمي',
    'ago_now': 'الآن',
    'ago_min': 'منذ {n} دقيقة',
    'ago_h': 'منذ {n} ساعة',
    'ago_d': 'منذ {n} يوم',
    'publish_success': 'تم النشر!',
    'vote_success': 'تم تسجيل الصوت!',
    'reg_success': 'تم تأكيد التسجيل!',
    'part_success': 'انضممت إلى التحدي!',
    'error_generic': 'حدث خطأ ما',
    'refresh': 'تحديث',
    'close': 'إغلاق',
    'save': 'حفظ',
    'cancel': 'إلغاء',
    'f_question': 'السؤال',
    'f_options': 'الخيارات (واحد لكل سطر)',
    'f_ends': 'ينتهي (اختياري)',
    'f_title': 'العنوان',
    'f_home': 'منتخب الوطن',
    'f_away': 'منتخب الضيف',
    'f_scores': 'خيارات النتيجة (واحد لكل سطر)',
    'f_desc': 'الوصف',
    'f_location': 'المكان',
    'f_start': 'يبدأ',
    'f_capacity': 'السعة (اختياري)',
    'f_rules': 'القواعد (واحد لكل سطر)',
    'f_prize': 'الجائزة (اختياري)',
    'f_iso': 'رمز البلد ISO2',
    'f_name': 'الاسم',
    'f_flag': 'العلم (إيموجي)',
    'f_qualified': 'متأهل (منطقة مفتوحة)',
    'f_accent': 'لون hex (اختياري)',
  },
};

// ═══════════════════════════════════════════════════════════════════════════
// 📄 PAGE
// ═══════════════════════════════════════════════════════════════════════════

class FanZonePage extends ConsumerStatefulWidget {
  const FanZonePage({super.key, this.initialTab = 0});
  final int initialTab; // 0 Accueil · 1 Par Pays · 2 Pronostics · 3 Votes · 4 Événements
  @override
  ConsumerState<FanZonePage> createState() => _FanZonePageState();
}

class _FanZonePageState extends ConsumerState<FanZonePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: 5,
    vsync: this,
    initialIndex: widget.initialTab < 0 ? 0 : (widget.initialTab > 4 ? 4 : widget.initialTab),
  );
  @override
  void initState() {
    super.initState();
    Future.microtask(
        () => ref.read(fanZoneProvider.notifier).ensureLoaded());
  }

  @override
  void dispose() {
    _tabs.dispose();
    _scroll.dispose();
    _composer.dispose();
    super.dispose();
  }

  void _toast(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(color: Colors.white)),
      backgroundColor: error ? _kRed : _kGreen,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
    ));
  }

  Future<void> _publish() async {
    final l = _FL.of(context);
    final text = _composer.text.trim();
    if (text.isEmpty) {
      _toast(l.t('need_login'), error: true);
      return;
    }
    FocusScope.of(context).unfocus();
    final post = await ref.read(fanZoneProvider.notifier).createPost(
          FanPostDraft(text: text),
        );
    if (post != null) {
      _composer.clear();
      _toast(l.t('publish_success'));
    } else {
      _toast(ref.read(fanZoneProvider).errorMessage ?? l.t('error_generic'),
          error: true);
    }
  }

  // ─── Ouverture des sheets ADMIN (création) ───
  void _openAdminPoll() => _showAdminSheet(const _AdminPollSheet());
  void _openAdminPrediction() => _showAdminSheet(const _AdminPredictionSheet());
  void _openAdminChallenge() => _showAdminSheet(const _AdminChallengeSheet());
  void _openAdminEvent() => _showAdminSheet(const _AdminEventSheet());
  void _openAdminZone() => _showAdminSheet(const _AdminZoneSheet());

  void _showAdminSheet(Widget sheet) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => sheet,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = _FL.of(context);
    final state = ref.watch(fanZoneProvider);
    final isAdmin = ref.watch(isAdminProvider);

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
              CustomScrollView(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  _buildAppBar(l, state, isAdmin),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _HeroBanner(l: l, onCta: _goComposer),
                          const SizedBox(height: 12),
                          _Composer(
                            controller: _composer,
                            isAdmin: isAdmin,
                            posting: state.isPosting,
                            onPublish: _publish,
                            onPhoto: () => _toast(l.t('admin_only'), error: true),
                            onVideo: () => _toast(l.t('admin_only'), error: true),
                            onPoll: _openAdminPoll,
                            onPrediction: _openAdminPrediction,
                            onChallenge: _openAdminChallenge,
                            onEvent: _openAdminEvent,
                          ),
                          const SizedBox(height: 14),
                        ],
                      ),
                    ),
                  ),
                  SliverFillRemaining(
                    hasScrollBody: true,
                    child: TabBarView(
                      controller: _tabs,
                      children: [
                        _AccueilTab(scroll: _scroll),
                        _CountriesTab(),
                        _PredictionsTab(isAdmin: isAdmin, onOpenAdmin: _openAdminPrediction),
                        _VotesTab(isAdmin: isAdmin, onOpenPoll: _openAdminPoll, onOpenChallenge: _openAdminChallenge),
                        _EventsTab(isAdmin: isAdmin, onOpenEvent: _openAdminEvent),
                      ],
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

  void _goComposer() {
    HapticFeedback.selectionClick();
    if (_scroll.hasClients) {
      _scroll.animateTo(0,
          duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic);
    }
  }

  SliverAppBar _buildAppBar(_FL l, FanZoneState state, bool isAdmin) {
    return SliverAppBar(
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 58,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded, color: _kText, size: 24),
        onPressed: () => Navigator.of(context).maybePop(),
      ),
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
          const _CafLogo(size: 34),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l.t('title'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: _kText,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        letterSpacing: 0.3)),
                Text(l.t('hosts_line'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: _kGreen,
                        fontWeight: FontWeight.w700,
                        fontSize: 9,
                        letterSpacing: 0.6)),
              ],
            ),
          ),
          if (isAdmin)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _kRed.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _kRed.withOpacity(0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.admin_panel_settings_rounded,
                      size: 12, color: _kRed),
                  const SizedBox(width: 4),
                  Text(l.t('admin_only'),
                      style: const TextStyle(
                          color: _kRed,
                          fontSize: 8,
                          fontWeight: FontWeight.w900)),
                ],
              ),
            ),
          const SizedBox(width: 6),
          IconButton(
            constraints: const BoxConstraints.tightFor(width: 38, height: 38),
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.refresh_rounded, color: _kGreen, size: 22),
            tooltip: l.t('refresh'),
            onPressed: () =>
                ref.read(fanZoneProvider.notifier).refresh(),
          ),
          const SizedBox(width: 6),
        ],
      ),
      bottom: TabBar(
        controller: _tabs,
        labelColor: _kGreen,
        unselectedLabelColor: _kFaint,
        indicatorColor: _kGreen,
        indicatorWeight: 3,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: _kLine,
        labelStyle:
            const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5),
        unselectedLabelStyle:
            const TextStyle(fontWeight: FontWeight.w600, fontSize: 11),
        tabs: [
          Tab(text: l.t('tab_home'), icon: const Icon(Icons.home_rounded, size: 18)),
          Tab(text: l.t('tab_countries'), icon: const Icon(Icons.public_rounded, size: 18)),
          Tab(text: l.t('tab_predictions'), icon: const Icon(Icons.emoji_events_rounded, size: 18)),
          Tab(text: l.t('tab_votes'), icon: const Icon(Icons.how_to_vote_rounded, size: 18)),
          Tab(text: l.t('tab_events'), icon: const Icon(Icons.event_rounded, size: 18)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌍 FOND BLANC — motifs 3 pays (identique home, compact)
// ═══════════════════════════════════════════════════════════════════════════

class _PageBackground extends StatelessWidget {
  const _PageBackground();
  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(painter: _TriPainter(), size: Size.infinite),
      ),
    );
  }
}

class _TriPainter extends CustomPainter {
  const _TriPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.4),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_kGreen.withOpacity(0.07), Colors.white.withOpacity(0)],
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.4)),
    );
    canvas.save();
    canvas.translate(w * 0.9, h * 0.1);
    canvas.rotate(-0.4);
    final shield = Rect.fromCenter(center: Offset.zero, width: w * 0.6, height: h * 0.18);
    canvas.drawOval(shield, Paint()..color = _kRed.withOpacity(0.10));
    canvas.drawOval(shield.deflate(w * 0.04), Paint()..color = _kGreen.withOpacity(0.09));
    canvas.restore();
    canvas.save();
    canvas.translate(-w * 0.15, h * 0.5);
    canvas.rotate(-0.38);
    final bw = w * 1.4;
    canvas.drawRect(Rect.fromLTWH(0, 0, bw, h * 0.04), Paint()..color = _kLime.withOpacity(0.10));
    canvas.drawRect(Rect.fromLTWH(0, h * 0.04, bw, h * 0.009), Paint()..color = _kYellow.withOpacity(0.18));
    canvas.drawRect(Rect.fromLTWH(0, h * 0.049, bw, h * 0.04), Paint()..color = _kCyan.withOpacity(0.10));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧊 VERRE DÉPOLI BLANC (compact, identique home)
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
    this.radius = 20,
    this.blur = 16,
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
      decoration: BoxDecoration(borderRadius: r, boxShadow: [
        BoxShadow(
          color: _kGreen.withOpacity(0.07),
          blurRadius: 22,
          offset: const Offset(0, 8),
        ),
      ]),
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
  final String? subtitle;
  final IconData icon;
  final Color color;
  const _SectionHeader({
    required this.title,
    required this.icon,
    this.subtitle,
    this.color = _kGreen,
  });
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 28,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [color, _kYellow],
            ),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 9),
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.10),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: _kText, fontSize: 14, fontWeight: FontWeight.w900)),
              if (subtitle != null)
                Text(subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _kFaint, fontSize: 9.5)),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String sub;
  final Color color;
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.sub,
    this.color = _kFaint,
  });
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 30),
          ),
          const SizedBox(height: 12),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: _kText, fontSize: 13, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(sub,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _kFaint, fontSize: 11, height: 1.4)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🖼️ HERO
// ═══════════════════════════════════════════════════════════════════════════

class _HeroBanner extends StatelessWidget {
  final _FL l;
  final VoidCallback onCta;
  const _HeroBanner({required this.l, required this.onCta});
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _kGreen.withOpacity(0.20),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          height: 168,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_kGreenDeep, _kGreen, Color(0xFF0E8A52)],
                  ),
                ),
              ),
              // Trophée décoratif
              PositionedDirectional(
                end: -10,
                bottom: -14,
                child: Opacity(
                  opacity: 0.28,
                  child: Icon(Icons.emoji_events_rounded,
                      size: 150, color: _kYellow),
                ),
              ),
              PositionedDirectional(
                top: 14,
                start: 16,
                end: 90,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: _kYellow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.groups_rounded,
                              size: 12, color: _kGreenDeep),
                          const SizedBox(width: 4),
                          Text('FAN ZONE',
                              style: const TextStyle(
                                  color: _kGreenDeep,
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.6)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(l.t('hero_title'),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            fontStyle: FontStyle.italic,
                            height: 1.1)),
                    const SizedBox(height: 6),
                    Text(l.t('hero_sub'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.92),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            height: 1.35)),
                  ],
                ),
              ),
              PositionedDirectional(
                start: 16,
                bottom: 16,
                child: Material(
                  color: _kYellow,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: onCta,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 9),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(l.t('hero_cta'),
                              style: const TextStyle(
                                  color: _kGreenDeep,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900)),
                          const SizedBox(width: 5),
                          Icon(
                              l.isRtl
                                  ? Icons.arrow_back_rounded
                                  : Icons.arrow_forward_rounded,
                                  size: 14,
                                  color: _kGreenDeep),
                        ],
                      ),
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
// ✍️ COMPOSER — boutons création ADMIN ONLY
// ═══════════════════════════════════════════════════════════════════════════

class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final bool isAdmin;
  final bool posting;
  final VoidCallback onPublish;
  final VoidCallback onPhoto;
  final VoidCallback onVideo;
  final VoidCallback onPoll;
  final VoidCallback onPrediction;
  final VoidCallback onChallenge;
  final VoidCallback onEvent;
  const _Composer({
    required this.controller,
    required this.isAdmin,
    required this.posting,
    required this.onPublish,
    required this.onPhoto,
    required this.onVideo,
    required this.onPoll,
    required this.onPrediction,
    required this.onChallenge,
    required this.onEvent,
  });

  @override
  Widget build(BuildContext context) {
    final l = _FL.of(context);
    return _Glass(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _kGreen.withOpacity(0.12),
                  border: Border.all(color: _kGreen.withOpacity(0.25)),
                ),
                child: const Icon(Icons.add_a_photo_rounded,
                    color: _kGreen, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: controller,
                  maxLines: 2,
                  minLengthLines: 2,
                  maxLength: 1000,
                  buildCounter: (_,
                          {required currentLength,
                          required isFocused,
                          maxLength}) =>
                      null,
                  decoration: InputDecoration(
                    hintText: l.t('composer_hint'),
                    hintStyle: const TextStyle(color: _kFaint, fontSize: 12.5),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ChipBtn(
                  icon: Icons.photo_library_rounded,
                  label: l.t('btn_photo'),
                  color: _kGreen,
                  onTap: onPhoto),
              _ChipBtn(
                  icon: Icons.videocam_rounded,
                  label: l.t('btn_video'),
                  color: _kCyan,
                  onTap: onVideo),
              // ⛔ ADMIN ONLY
              if (isAdmin) ...[
                _ChipBtn(
                    icon: Icons.poll_rounded,
                    label: l.t('btn_poll'),
                    color: _kOrange,
                    onTap: onPoll),
                _ChipBtn(
                    icon: Icons.emoji_events_rounded,
                    label: l.t('btn_prediction'),
                    color: _kRed,
                    onTap: onPrediction),
                _ChipBtn(
                    icon: Icons.celebration_rounded,
                    label: l.t('btn_challenge'),
                    color: _kLime,
                    onTap: onChallenge),
                _ChipBtn(
                    icon: Icons.event_rounded,
                    label: l.t('btn_event'),
                    color: _kGreenDeep,
                    onTap: onEvent),
              ],
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 44,
            child: FilledButton.icon(
              onPressed: posting ? null : onPublish,
              style: FilledButton.styleFrom(
                backgroundColor: _kGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              icon: posting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.send_rounded, size: 18),
              label: Text(posting ? l.t('posting') : l.t('btn_publish'),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 12.5)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChipBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ChipBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withOpacity(0.10),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withOpacity(0.35)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 5),
              Text(label,
                  style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏠 ONGLET ACCUEIL — feed + sidebar (responsive 2 panneaux)
// ═══════════════════════════════════════════════════════════════════════════

class _AccueilTab extends ConsumerWidget {
  final ScrollController scroll;
  const _AccueilTab({required this.scroll});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(fanZoneProvider);
    final l = _FL.of(context);

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 880;
      final feed = _FeedColumn(state: state, l: l);
      final side = _SidebarColumn(state: state, l: l);
      if (wide) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: SingleChildScrollView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(14, 4, 8, 120),
              child: feed,
            )),
            SizedBox(
              width: 330,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(8, 4, 14, 120),
                child: side,
              ),
            ),
          ],
        );
      }
      return SingleChildScrollView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Sur mobile : highlights d'abord (match + sondage express)
            _MobileHighlights(state: state, l: l),
            const SizedBox(height: 14),
            feed,
            const SizedBox(height: 14),
            side,
          ],
        ),
      );
    });
  }
}

class _MobileHighlights extends StatelessWidget {
  final FanZoneState state;
  final _FL l;
  const _MobileHighlights({required this.state, required this.l});
  @override
  Widget build(BuildContext context) {
    final poll = state.featuredPoll;
    if (poll == null) return const SizedBox.shrink();
    return _ExpressPollCard(poll: poll);
  }
}

class _FeedColumn extends StatelessWidget {
  final FanZoneState state;
  final _FL l;
  const _FeedColumn({required this.state, required this.l});
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeader(title: l.t('tab_home'), icon: Icons.dynamic_feed_rounded),
        const SizedBox(height: 10),
        if (state.posts.isEmpty)
          _Glass(
            child: _EmptyState(
              icon: Icons.forum_rounded,
              title: l.t('empty_feed'),
              sub: l.t('empty_feed_sub'),
            ),
          )
        else
          for (final p in state.posts) FanPostCard(post: p),
      ],
    );
  }
}

class _SidebarColumn extends ConsumerWidget {
  final FanZoneState state;
  final _FL l;
  const _SidebarColumn({required this.state, required this.l});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 🏆 Classement
        _Glass(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.emoji_events_rounded,
                      color: _kYellow, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(l.t('leaderboard_title'),
                        style: const TextStyle(
                            color: _kText,
                            fontSize: 13,
                            fontWeight: FontWeight.w900)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: _kGreen.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(l.t('top3'),
                        style: const TextStyle(
                            color: _kGreen,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (state.leaderboard.isEmpty)
                Text(l.t('empty_feed'),
                    style: const TextStyle(color: _kFaint, fontSize: 11))
              else
                for (final e in state.leaderboard.take(3))
                  _RankRow(entry: e),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // 📖 Stories
        _Glass(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.local_fire_department_rounded,
                      color: _kOrange, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(l.t('stories_title'),
                        style: const TextStyle(
                            color: _kText,
                            fontSize: 13,
                            fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (state.stories.isEmpty)
                Text(l.t('empty_feed'),
                    style: const TextStyle(color: _kFaint, fontSize: 11))
              else
                SizedBox(
                  height: 64,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: state.stories.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, i) {
                      if (i == 0) {
                        return _StoryAdd();
                      }
                      final s = state.stories[i - 1];
                      return _StoryThumb(story: s);
                    },
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // 🌍 Pays qualifiés (admin après qualification)
        _Glass(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.public_rounded, color: _kCyan, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(l.t('countries_title'),
                        style: const TextStyle(
                            color: _kText,
                            fontSize: 13,
                            fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (state.qualifiedZones.isEmpty)
                Text(l.t('countries_empty'),
                    style: const TextStyle(color: _kFaint, fontSize: 11))
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final z in state.qualifiedZones.take(8))
                      _CountryPill(zone: z),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // 🧩 Autres activités
        _Glass(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SectionHeader(
                  title: l.t('activities_title'),
                  icon: Icons.grid_view_rounded,
                  color: _kGreen),
              const SizedBox(height: 12),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.05,
                children: [
                  _ActivityTile(icon: Icons.quiz_rounded, label: l.t('act_quiz'), color: _kYellow),
                  _ActivityTile(icon: Icons.celebration_rounded, label: l.t('act_challenges'), color: _kLime),
                  _ActivityTile(icon: Icons.photo_library_rounded, label: l.t('act_gallery'), color: _kCyan),
                  _ActivityTile(icon: Icons.smart_display_rounded, label: l.t('act_videos'), color: _kRed),
                  _ActivityTile(icon: Icons.event_rounded, label: l.t('act_events'), color: _kOrange),
                  _ActivityTile(icon: Icons.forum_rounded, label: l.t('act_chat'), color: _kGreen),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RankRow extends StatelessWidget {
  final FanLeaderboardEntry entry;
  const _RankRow({required this.entry});
  @override
  Widget build(BuildContext context) {
    final medal = entry.rank == 1
        ? _kYellow
        : entry.rank == 2
            ? const Color(0xFFBFC0C0)
            : const Color(0xFFCD7F32);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: medal.withOpacity(0.18),
              shape: BoxShape.circle,
              border: Border.all(color: medal.withOpacity(0.5)),
            ),
            child: Center(
              child: Text('${entry.rank}',
                  style: TextStyle(
                      color: medal,
                      fontSize: 11,
                      fontWeight: FontWeight.w900)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(entry.user.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: _kText,
                    fontSize: 12,
                    fontWeight: FontWeight.w700)),
          ),
          Text('${(entry.user.points / 1000).toStringAsFixed(1)}k pts',
              style: const TextStyle(
                  color: _kGreen, fontSize: 10.5, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _StoryAdd extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 64,
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kGreen.withOpacity(0.3)),
      ),
      child: const Center(
        child: Icon(Icons.add_circle_outline, color: _kGreen, size: 22),
      ),
    );
  }
}

class _StoryThumb extends StatelessWidget {
  final FanStory story;
  const _StoryThumb({required this.story});
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
                color: story.seen ? _kFaint : _kGreen, width: 2),
          ),
          child: ClipOval(
            child: story.thumbUrl.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: story.thumbUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(color: _kLine),
                    errorWidget: (_, __, ___) =>
                        Container(color: _kGreen.withOpacity(0.12)),
                  )
                : Container(color: _kGreen.withOpacity(0.12)),
          ),
        ),
        const SizedBox(height: 3),
        SizedBox(
          width: 56,
          child: Text(story.userName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _kMuted, fontSize: 8.5)),
        ),
      ],
    );
  }
}

class _CountryPill extends StatelessWidget {
  final FanZoneCountry zone;
  const _CountryPill({required this.zone});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kLine),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(zone.flag, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 6),
          Text(zone.name,
              style: const TextStyle(
                  color: _kText, fontSize: 11, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _ActivityTile({
    required this.icon,
    required this.label,
    required this.color,
  });
  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {},
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 5),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: _kText,
                      fontSize: 9,
                      fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📊 SONDAGE EXPRESS (carte réutilisable + vote user)
// ═══════════════════════════════════════════════════════════════════════════

class _ExpressPollCard extends ConsumerWidget {
  final FanPoll poll;
  const _ExpressPollCard({required this.poll});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = _FL.of(context);
    final total = poll.computedTotal;
    return _Glass(
      tint: const Color(0xCCF0FBF5),
      border: _kGreen.withOpacity(0.30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.how_to_vote_rounded,
                  color: _kGreen, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(l.t('express_poll_title'),
                    style: const TextStyle(
                        color: _kGreen,
                        fontSize: 12,
                        fontWeight: FontWeight.w900)),
              ),
              if (poll.endsAt != null)
                Text(_remaining(poll.endsAt!),
                    style: const TextStyle(
                        color: _kOrange,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 8),
          Text(poll.question,
              style: const TextStyle(
                  color: _kText, fontSize: 13, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          for (final o in poll.options)
            _PollOptionRow(
              option: o,
              total: total,
              selected: poll.votedOptionId == o.id,
              enabled: poll.isOpen && !poll.hasVoted,
              onTap: () async {
                final ok = await ref
                    .read(fanZoneProvider.notifier)
                    .votePoll(poll.id, o.id);
                if (ok && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(l.t('vote_success'),
                        style: const TextStyle(color: Colors.white)),
                    backgroundColor: _kGreen,
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 1),
                  ));
                }
              },
            ),
          const SizedBox(height: 6),
          Text(l.t('total_votes', args: {'n': '$total'}),
              style: const TextStyle(color: _kFaint, fontSize: 10)),
        ],
      ),
    );
  }

  static String _remaining(DateTime end) {
    final d = end.difference(DateTime.now());
    if (d.isNegative) return '—';
    if (d.inDays > 0) return '${d.inDays}j ${d.inHours}h';
    if (d.inHours > 0) return '${d.inHours}h ${d.inMinutes}min';
    return '${d.inMinutes}min';
  }
}

class _PollOptionRow extends StatelessWidget {
  final FanVoteOption option;
  final int total;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  const _PollOptionRow({
    required this.option,
    required this.total,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pct = option.percentOf(total);
    final showBars = selected || !enabled;
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: selected
                ? _kGreen.withOpacity(0.12)
                : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: selected ? _kGreen : _kLine, width: selected ? 1.6 : 1),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  if (option.flag != null) ...[
                    Text(option.flag!,
                        style: const TextStyle(fontSize: 15)),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Text(option.label,
                        style: TextStyle(
                            color: _kText,
                            fontSize: 12,
                            fontWeight:
                                selected ? FontWeight.w800 : FontWeight.w600)),
                  ),
                  if (showBars)
                    Text('${pct.toStringAsFixed(0)}%',
                        style: const TextStyle(
                            color: _kGreen,
                            fontSize: 11,
                            fontWeight: FontWeight.w900)),
                  if (!showBars && enabled)
                    const Icon(Icons.radio_button_unchecked_rounded,
                        size: 16, color: _kFaint),
                ],
              ),
              if (showBars) ...[
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct / 100,
                    minHeight: 6,
                    backgroundColor: _kLine,
                    valueColor: AlwaysStoppedAnimation(
                        selected ? _kGreen : _kFaint),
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
// 🌍 ONGLET PAR PAYS (zones admin — vide avant qualification)
// ═══════════════════════════════════════════════════════════════════════════

class _CountriesTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(fanZoneProvider);
    final l = _FL.of(context);
    final zones = state.qualifiedZones;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionHeader(
              title: l.t('countries_title'),
              icon: Icons.public_rounded,
              color: _kCyan,
              subtitle: l.t('tab_countries')),
          const SizedBox(height: 12),
          if (zones.isEmpty)
            _Glass(
              child: _EmptyState(
                icon: Icons.hourglass_bottom_rounded,
                title: l.t('countries_empty'),
                sub: l.t('countries_empty_sub'),
                color: _kCyan,
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.25,
              ),
              itemCount: zones.length,
              itemBuilder: (_, i) => _ZoneCard(zone: zones[i]),
            ),
        ],
      ),
    );
  }
}

class _ZoneCard extends StatelessWidget {
  final FanZoneCountry zone;
  const _ZoneCard({required this.zone});
  @override
  Widget build(BuildContext context) {
    return _Glass(
      radius: 18,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(zone.flag, style: const TextStyle(fontSize: 30)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(zone.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: _kText,
                            fontSize: 14,
                            fontWeight: FontWeight.w900)),
                    Text('#${zone.iso.toUpperCase()}',
                        style: const TextStyle(
                            color: _kGreen,
                            fontSize: 10,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ],
          ),
          Row(
            children: [
              _MiniStat(icon: Icons.article_rounded, value: '${zone.postCount}'),
              const SizedBox(width: 12),
              _MiniStat(icon: Icons.people_rounded, value: '${zone.memberCount}'),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String value;
  const _MiniStat({required this.icon, required this.value});
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 13, color: _kFaint),
        const SizedBox(width: 4),
        Text(value,
            style: const TextStyle(
                color: _kMuted, fontSize: 11, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎯 ONGLET PRONOSTICS (admin crée · user vote)
// ═══════════════════════════════════════════════════════════════════════════

class _PredictionsTab extends ConsumerWidget {
  final bool isAdmin;
  final VoidCallback onOpenAdmin;
  const _PredictionsTab({required this.isAdmin, required this.onOpenAdmin});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(fanZoneProvider);
    final l = _FL.of(context);
    final preds = state.openPredictions;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _SectionHeader(
                    title: l.t('predictions_title'),
                    icon: Icons.emoji_events_rounded,
                    color: _kRed),
              ),
              if (isAdmin)
                TextButton.icon(
                  onPressed: onOpenAdmin,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: Text(l.t('admin_create'),
                      style: const TextStyle(
                          color: _kRed,
                          fontSize: 11,
                          fontWeight: FontWeight.w800)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (preds.isEmpty)
            _Glass(
              child: _EmptyState(
                icon: Icons.emoji_events_outlined,
                title: l.t('predictions_empty'),
                sub: l.t('predictions_empty_sub'),
                color: _kRed,
              ),
            )
          else
            for (final p in preds) _PredictionCard(pred: p),
        ],
      ),
    );
  }
}

class _PredictionCard extends ConsumerWidget {
  final FanPrediction pred;
  const _PredictionCard({required this.pred});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = _FL.of(context);
    final total = pred.computedTotal;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kLine),
        boxShadow: [
          BoxShadow(
            color: _kGreen.withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                _kRed.withOpacity(0.10),
                _kYellow.withOpacity(0.12),
              ]),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(17)),
              border: const Border(bottom: BorderSide(color: _kLine)),
            ),
            child: Row(
              children: [
                Text(pred.homeFlag, style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(pred.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: _kText,
                          fontSize: 13,
                          fontWeight: FontWeight.w900)),
                ),
                Text(pred.awayFlag, style: const TextStyle(fontSize: 22)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final o in pred.options)
                  _PollOptionRow(
                    option: o,
                    total: total,
                    selected: pred.votedOptionId == o.id,
                    enabled: pred.isOpen && !pred.hasVoted,
                    onTap: () async {
                      final ok = await ref
                          .read(fanZoneProvider.notifier)
                          .votePrediction(pred.id, o.id);
                      if (ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(l.t('vote_success'),
                              style: const TextStyle(color: Colors.white)),
                          backgroundColor: _kGreen,
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 1),
                        ));
                      }
                    },
                  ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(l.t('total_votes', args: {'n': '$total'}),
                        style: const TextStyle(
                            color: _kFaint, fontSize: 10)),
                    if (pred.endsAt != null)
                      Text(
                          l.t('ends_in',
                              args: {'t': _ExpressPollCard._remaining(pred.endsAt!)}),
                          style: const TextStyle(
                              color: _kOrange,
                              fontSize: 10,
                              fontWeight: FontWeight.w800)),
                  ],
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
// 🗳️ ONGLET VOTES (sondages + défis — admin crée · user vote/participe)
// ═══════════════════════════════════════════════════════════════════════════

class _VotesTab extends ConsumerWidget {
  final bool isAdmin;
  final VoidCallback onOpenPoll;
  final VoidCallback onOpenChallenge;
  const _VotesTab({
    required this.isAdmin,
    required this.onOpenPoll,
    required this.onOpenChallenge,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(fanZoneProvider);
    final l = _FL.of(context);
    final polls = state.polls.where((p) => p.isOpen).toList();
    final challenges = state.openChallenges;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ─── Sondages ───
          Row(
            children: [
              Expanded(
                child: _SectionHeader(
                    title: l.t('votes_title'),
                    icon: Icons.how_to_vote_rounded,
                    color: _kOrange),
              ),
              if (isAdmin)
                TextButton.icon(
                  onPressed: onOpenPoll,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: Text(l.t('btn_poll'),
                      style: const TextStyle(
                          color: _kOrange,
                          fontSize: 11,
                          fontWeight: FontWeight.w800)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (polls.isEmpty)
            _Glass(
              child: _EmptyState(
                icon: Icons.poll_outlined,
                title: l.t('polls_empty'),
                sub: l.t('predictions_empty_sub'),
                color: _kOrange,
              ),
            )
          else
            for (final p in polls) _ExpressPollCard(poll: p),

          const SizedBox(height: 18),

          // ─── Défis ───
          Row(
            children: [
              Expanded(
                child: _SectionHeader(
                    title: l.t('challenges_title'),
                    icon: Icons.celebration_rounded,
                    color: _kLime),
              ),
              if (isAdmin)
                TextButton.icon(
                  onPressed: onOpenChallenge,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: Text(l.t('btn_challenge'),
                      style: const TextStyle(
                          color: _kLime,
                          fontSize: 11,
                          fontWeight: FontWeight.w800)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (challenges.isEmpty)
            _Glass(
              child: _EmptyState(
                icon: Icons.celebration_outlined,
                title: l.t('challenges_empty'),
                sub: l.t('predictions_empty_sub'),
                color: _kLime,
              ),
            )
          else
            for (final c in challenges) _ChallengeCard(challenge: c),
        ],
      ),
    );
  }
}

class _ChallengeCard extends ConsumerWidget {
  final FanChallenge challenge;
  const _ChallengeCard({required this.challenge});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = _FL.of(context);
    final hasMedia =
        challenge.imageUrl != null && challenge.imageUrl!.isNotEmpty;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kLime.withOpacity(0.40)),
        boxShadow: [
          BoxShadow(
            color: _kGreen.withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasMedia)
            AspectRatio(
              aspectRatio: 16 / 8,
              child: CachedNetworkImage(
                imageUrl: challenge.imageUrl!,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(color: _kLine),
                errorWidget: (_, __, ___) => Container(
                  color: _kLime.withOpacity(0.15),
                  child: const Icon(Icons.celebration_rounded,
                      color: _kLime, size: 34),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.celebration_rounded,
                        color: _kLime, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(challenge.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: _kText,
                              fontSize: 14,
                              fontWeight: FontWeight.w900)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(challenge.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: _kMuted, fontSize: 12, height: 1.4)),
                if (challenge.prize != null &&
                    challenge.prize!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.card_giftcard_rounded,
                          size: 14, color: _kYellow),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(challenge.prize!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: _kGreenDeep,
                                fontSize: 11,
                                fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                ],
                if (challenge.rules.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  for (final r in challenge.rules.take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            margin: const EdgeInsets.only(top: 5),
                            width: 5,
                            height: 5,
                            decoration: const BoxDecoration(
                              color: _kLime,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(r,
                                style: const TextStyle(
                                    color: _kMuted,
                                    fontSize: 10.5,
                                    height: 1.3)),
                          ),
                        ],
                      ),
                    ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.groups_rounded,
                        size: 14, color: _kFaint),
                    const SizedBox(width: 5),
                    Text('${challenge.participationCount}',
                        style: const TextStyle(
                            color: _kMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700)),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed:
                          challenge.participatedByMe || !challenge.isOpen
                              ? null
                              : () async {
                                  HapticFeedback.selectionClick();
                                  final ok = await ref
                                      .read(fanZoneProvider.notifier)
                                      .participateChallenge(challenge.id);
                                  if (ok && context.mounted) {
                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(SnackBar(
                                      content: Text(l.t('part_success'),
                                          style: const TextStyle(
                                              color: Colors.white)),
                                      backgroundColor: _kLime,
                                      behavior: SnackBarBehavior.floating,
                                      duration:
                                          const Duration(seconds: 2),
                                    ));
                                  }
                                },
                      style: FilledButton.styleFrom(
                        backgroundColor: challenge.participatedByMe
                            ? _kFaint
                            : _kLime,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 9),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: Icon(
                          challenge.participatedByMe
                              ? Icons.check_rounded
                              : Icons.add_rounded,
                          size: 16),
                      label: Text(
                          challenge.participatedByMe
                              ? l.t('participated')
                              : l.t('participate'),
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 11.5)),
                    ),
                  ],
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
// 📅 ONGLET ÉVÉNEMENTS (admin crée · user s'inscrit)
// ═══════════════════════════════════════════════════════════════════════════

class _EventsTab extends ConsumerWidget {
  final bool isAdmin;
  final VoidCallback onOpenEvent;
  const _EventsTab({required this.isAdmin, required this.onOpenEvent});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(fanZoneProvider);
    final l = _FL.of(context);
    final events = state.upcomingEvents;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _SectionHeader(
                    title: l.t('events_title'),
                    icon: Icons.event_rounded,
                    color: _kGreenDeep),
              ),
              if (isAdmin)
                TextButton.icon(
                  onPressed: onOpenEvent,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: Text(l.t('btn_event'),
                      style: const TextStyle(
                          color: _kGreenDeep,
                          fontSize: 11,
                          fontWeight: FontWeight.w800)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (events.isEmpty)
            _Glass(
              child: _EmptyState(
                icon: Icons.event_busy_rounded,
                title: l.t('events_empty'),
                sub: l.t('predictions_empty_sub'),
                color: _kGreenDeep,
              ),
            )
          else
            for (final e in events) _EventCard(event: e),
        ],
      ),
    );
  }
}

class _EventCard extends ConsumerWidget {
  final FanEvent event;
  const _EventCard({required this.event});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = _FL.of(context);
    final spots = event.capacity != null
        ? (event.capacity! - event.registeredCount).clamp(0, 999999)
        : null;
    final hasCover =
        event.coverUrl != null && event.coverUrl!.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kLine),
        boxShadow: [
          BoxShadow(
            color: _kGreen.withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasCover)
            AspectRatio(
              aspectRatio: 16 / 7,
              child: CachedNetworkImage(
                imageUrl: event.coverUrl!,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(color: _kLine),
                errorWidget: (_, __, ___) => Container(
                  color: _kGreen.withOpacity(0.12),
                  child: const Icon(Icons.event_rounded,
                      color: _kGreen, size: 34),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    // Bloc date (calendrier)
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            _kGreen.withOpacity(0.14),
                            _kYellow.withOpacity(0.16),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _kGreen.withOpacity(0.25)),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${event.startsAt.day}',
                              style: const TextStyle(
                                  color: _kGreenDeep,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  height: 1.0)),
                          Text(_monthShort(event.startsAt),
                              style: const TextStyle(
                                  color: _kGreen,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(event.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: _kText,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900)),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.place_rounded,
                                  size: 12, color: _kFaint),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(event.location,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: _kMuted, fontSize: 11)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(Icons.schedule_rounded,
                                  size: 12, color: _kFaint),
                              const SizedBox(width: 4),
                              Text(_timeOf(event.startsAt),
                                  style: const TextStyle(
                                      color: _kMuted, fontSize: 11)),
                              if (event.tag != null &&
                                  event.tag!.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: _kCyan.withOpacity(0.14),
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                  child: Text(event.tag!,
                                      style: const TextStyle(
                                          color: _kCyan,
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.w800)),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(event.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: _kMuted, fontSize: 12, height: 1.4)),
                const SizedBox(height: 12),
                // Jauge de remplissage si capacité connue
                if (event.capacity != null && event.capacity! > 0) ...[
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: event.fillRatio,
                            minHeight: 6,
                            backgroundColor: _kLine,
                            valueColor: AlwaysStoppedAnimation(
                                event.isFull ? _kRed : _kGreen),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('${event.registeredCount}/${event.capacity}',
                          style: const TextStyle(
                              color: _kMuted,
                              fontSize: 10,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    if (spots != null)
                      Expanded(
                        child: Text(
                            event.isFull
                                ? l.t('full')
                                : l.t('spots_left', args: {'n': '$spots'}),
                            style: TextStyle(
                                color: event.isFull ? _kRed : _kGreen,
                                fontSize: 11,
                                fontWeight: FontWeight.w800)),
                      )
                    else
                      const Spacer(),
                    FilledButton.icon(
                      onPressed: event.isFull && !event.registeredByMe
                          ? null
                          : () async {
                              HapticFeedback.selectionClick();
                              final ok = await ref
                                  .read(fanZoneProvider.notifier)
                                  .registerEvent(event.id);
                              if (ok && context.mounted) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(SnackBar(
                                  content: Text(l.t('reg_success'),
                                      style: const TextStyle(
                                          color: Colors.white)),
                                  backgroundColor: _kGreen,
                                  behavior: SnackBarBehavior.floating,
                                  duration: const Duration(seconds: 2),
                                ));
                              }
                            },
                      style: FilledButton.styleFrom(
                        backgroundColor:
                            event.registeredByMe ? _kFaint : _kGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 9),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: Icon(
                          event.registeredByMe
                              ? Icons.check_rounded
                              : Icons.person_add_alt_1_rounded,
                          size: 16),
                      label: Text(
                          event.registeredByMe
                              ? l.t('registered')
                              : l.t('register'),
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 11.5)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _monthShort(DateTime d) {
    const m = [
      'JAN', 'FEV', 'MAR', 'AVR', 'MAI', 'JUI',
      'JUL', 'AOU', 'SEP', 'OCT', 'NOV', 'DEC'
    ];
    return m[(d.month - 1).clamp(0, 11)];
  }

  static String _timeOf(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

// ═══════════════════════════════════════════════════════════════════════════
// ⛔ SHEETS ADMIN (création — adminCreate* gardées par le notifier)
// ═══════════════════════════════════════════════════════════════════════════

/// Coque blanche verre dépoli commune à toutes les sheets admin.
class _AdminSheetShell extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final Widget child;
  const _AdminSheetShell({
    required this.title,
    required this.icon,
    required this.color,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final l = _FL.of(context);
    return Directionality(
      textDirection: l.isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.5,
        maxChildSize: 0.92,
        expand: false,
        builder: (context, scroll) => Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
            border: const Border(top: BorderSide(color: _kLine)),
          ),
          child: ListView(
            controller: scroll,
            padding: EdgeInsets.fromLTRB(
                18, 12, 18, MediaQuery.of(context).viewInsets.bottom + 24),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _kGreen.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: color.withOpacity(0.3)),
                    ),
                    child: Icon(icon, color: color, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(title,
                        style: const TextStyle(
                            color: _kText,
                            fontSize: 15,
                            fontWeight: FontWeight.w900)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _kRed.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _kRed.withOpacity(0.35)),
                    ),
                    child: Text(l.t('admin_only'),
                        style: const TextStyle(
                            color: _kRed,
                            fontSize: 8,
                            fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Champ texte standardisé pour les forms admin.
class _AdminField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final int maxLines;
  final TextInputType? kb;
  final String? hint;
  const _AdminField({
    required this.ctrl,
    required this.label,
    this.maxLines = 1,
    this.kb,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: ctrl,
        maxLines: maxLines,
        keyboardType: kb,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: const TextStyle(color: _kMuted, fontSize: 12),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _kLine)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _kLine)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _kGreen, width: 1.6)),
        ),
      ),
    );
  }
}

/// Bouton « Enregistrer » réutilisable (état loading inclus).
class _AdminSaveButton extends StatelessWidget {
  final bool saving;
  final Color color;
  final VoidCallback onPressed;
  const _AdminSaveButton({
    required this.saving,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final l = _FL.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: SizedBox(
        width: double.infinity,
        height: 48,
        child: FilledButton.icon(
          onPressed: saving ? null : onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14)),
          ),
          icon: saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.check_rounded, size: 18),
          label: Text(saving ? '…' : l.t('save'),
              style:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
        ),
      ),
    );
  }
}

// ─── 1. SONDAGE ───
class _AdminPollSheet extends ConsumerStatefulWidget {
  const _AdminPollSheet();
  @override
  ConsumerState<_AdminPollSheet> createState() => _AdminPollSheetState();
}

class _AdminPollSheetState extends ConsumerState<_AdminPollSheet> {
  final _q = TextEditingController();
  final _opts = TextEditingController();
  final _ends = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _opts.text = '';
  }

  @override
  void dispose() {
    _q.dispose();
    _opts.dispose();
    _ends.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = _FL.of(context);
    final options = _opts.text
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (_q.text.trim().isEmpty || options.length < 2) {
      _snack(l.t('error_generic'), _kRed);
      return;
    }
    setState(() => _saving = true);
    final res = await ref.read(fanZoneProvider.notifier).adminCreatePoll(
          question: _q.text.trim(),
          optionLabels: options,
          endsAt: DateTime.tryParse(_ends.text.trim()),
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (res != null) {
      Navigator.pop(context);
      _snack(l.t('publish_success'), _kGreen);
    } else {
      _snack(ref.read(fanZoneProvider).errorMessage ?? l.t('error_generic'),
          _kRed);
    }
  }

  void _snack(String msg, Color bg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(color: Colors.white)),
      backgroundColor: bg,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = _FL.of(context);
    return _AdminSheetShell(
      title: l.t('btn_poll'),
      icon: Icons.poll_rounded,
      color: _kOrange,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _AdminField(ctrl: _q, label: l.t('f_question')),
          _AdminField(
              ctrl: _opts,
              label: l.t('f_options'),
              maxLines: 5,
              hint: 'Option 1\nOption 2\nOption 3'),
          _AdminField(
              ctrl: _ends,
              label: l.t('f_ends'),
              hint: '2027-06-20 18:00',
              kb: TextInputType.datetime),
          _AdminSaveButton(
              saving: _saving, color: _kOrange, onPressed: _save),
        ],
      ),
    );
  }
}

// ─── 2. PRONOSTIC ───
class _AdminPredictionSheet extends ConsumerStatefulWidget {
  const _AdminPredictionSheet();
  @override
  ConsumerState<_AdminPredictionSheet> createState() =>
      _AdminPredictionSheetState();
}

class _AdminPredictionSheetState
    extends ConsumerState<_AdminPredictionSheet> {
  final _title = TextEditingController();
  final _home = TextEditingController();
  final _homeFlag = TextEditingController(text: '🏳️');
  final _away = TextEditingController();
  final _awayFlag = TextEditingController(text: '🏳️');
  final _scores = TextEditingController();
  final _ends = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _home.dispose();
    _homeFlag.dispose();
    _away.dispose();
    _awayFlag.dispose();
    _scores.dispose();
    _ends.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = _FL.of(context);
    final scores = _scores.text
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (_title.text.trim().isEmpty ||
        _home.text.trim().isEmpty ||
        _away.text.trim().isEmpty ||
        scores.isEmpty) {
      _snack(l.t('error_generic'), _kRed);
      return;
    }
    setState(() => _saving = true);
    final res = await ref
        .read(fanZoneProvider.notifier)
        .adminCreatePrediction(
          title: _title.text.trim(),
          homeLabel: _home.text.trim(),
          homeFlag:
              _homeFlag.text.trim().isEmpty ? '🏳️' : _homeFlag.text.trim(),
          awayLabel: _away.text.trim(),
          awayFlag:
              _awayFlag.text.trim().isEmpty ? '🏳️' : _awayFlag.text.trim(),
          scoreOptions: scores,
          endsAt: DateTime.tryParse(_ends.text.trim()),
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (res != null) {
      Navigator.pop(context);
      _snack(l.t('publish_success'), _kGreen);
    } else {
      _snack(ref.read(fanZoneProvider).errorMessage ?? l.t('error_generic'),
          _kRed);
    }
  }

  void _snack(String msg, Color bg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(color: Colors.white)),
      backgroundColor: bg,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = _FL.of(context);
    return _AdminSheetShell(
      title: l.t('btn_prediction'),
      icon: Icons.emoji_events_rounded,
      color: _kRed,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _AdminField(ctrl: _title, label: l.t('f_title')),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                  child: _AdminField(ctrl: _home, label: l.t('f_home'))),
              const SizedBox(width: 8),
              SizedBox(
                  width: 72,
                  child: _AdminField(ctrl: _homeFlag, label: l.t('f_flag'))),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                  child: _AdminField(ctrl: _away, label: l.t('f_away'))),
              const SizedBox(width: 8),
              SizedBox(
                  width: 72,
                  child: _AdminField(ctrl: _awayFlag, label: l.t('f_flag'))),
            ],
          ),
          _AdminField(
              ctrl: _scores,
              label: l.t('f_scores'),
              maxLines: 4,
              hint: '2-1\n1-1\n0-2'),
          _AdminField(
              ctrl: _ends,
              label: l.t('f_ends'),
              hint: '2027-06-20 18:00',
              kb: TextInputType.datetime),
          _AdminSaveButton(
              saving: _saving, color: _kRed, onPressed: _save),
        ],
      ),
    );
  }
}

// ─── 3. DÉFI / CHALLENGE ───
class _AdminChallengeSheet extends ConsumerStatefulWidget {
  const _AdminChallengeSheet();
  @override
  ConsumerState<_AdminChallengeSheet> createState() =>
      _AdminChallengeSheetState();
}

class _AdminChallengeSheetState
    extends ConsumerState<_AdminChallengeSheet> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _rules = TextEditingController();
  final _prize = TextEditingController();
  final _image = TextEditingController();
  final _ends = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _rules.dispose();
    _prize.dispose();
    _image.dispose();
    _ends.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = _FL.of(context);
    if (_title.text.trim().isEmpty) {
      _snack(l.t('error_generic'), _kRed);
      return;
    }
    setState(() => _saving = true);
    final res = await ref
        .read(fanZoneProvider.notifier)
        .adminCreateChallenge(
          title: _title.text.trim(),
          description: _desc.text.trim(),
          rules: _rules.text
              .split('\n')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList(),
          prize: _prize.text.trim().isEmpty ? null : _prize.text.trim(),
          imageUrl: _image.text.trim().isEmpty ? null : _image.text.trim(),
          endsAt: DateTime.tryParse(_ends.text.trim()),
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (res != null) {
      Navigator.pop(context);
      _snack(l.t('publish_success'), _kGreen);
    } else {
      _snack(ref.read(fanZoneProvider).errorMessage ?? l.t('error_generic'),
          _kRed);
    }
  }

  void _snack(String msg, Color bg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(color: Colors.white)),
      backgroundColor: bg,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = _FL.of(context);
    return _AdminSheetShell(
      title: l.t('btn_challenge'),
      icon: Icons.celebration_rounded,
      color: _kLime,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _AdminField(ctrl: _title, label: l.t('f_title')),
          _AdminField(ctrl: _desc, label: l.t('f_desc'), maxLines: 3),
          _AdminField(
              ctrl: _rules,
              label: l.t('f_rules'),
              maxLines: 4,
              hint: 'Règle 1\nRègle 2'),
          _AdminField(ctrl: _prize, label: l.t('f_prize')),
          _AdminField(ctrl: _image, label: 'Image URL'),
          _AdminField(
              ctrl: _ends,
              label: l.t('f_ends'),
              hint: '2027-07-01 23:59',
              kb: TextInputType.datetime),
          _AdminSaveButton(
              saving: _saving, color: _kLime, onPressed: _save),
        ],
      ),
    );
  }
}

// ─── 4. ÉVÉNEMENT ───
class _AdminEventSheet extends ConsumerStatefulWidget {
  const _AdminEventSheet();
  @override
  ConsumerState<_AdminEventSheet> createState() => _AdminEventSheetState();
}

class _AdminEventSheetState extends ConsumerState<_AdminEventSheet> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _loc = TextEditingController();
  final _cap = TextEditingController();
  final _cover = TextEditingController();
  final _tag = TextEditingController();
  DateTime _start = DateTime.now().add(const Duration(days: 1));
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _loc.dispose();
    _cap.dispose();
    _cover.dispose();
    _tag.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 730)),
      helpText: _FL.of(context).t('f_start'),
    );
    if (picked == null) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_start),
    );
    setState(() => _start = t == null
        ? DateTime(picked.year, picked.month, picked.day)
        : DateTime(picked.year, picked.month, picked.day, t.hour, t.minute));
  }

  Future<void> _save() async {
    final l = _FL.of(context);
    if (_title.text.trim().isEmpty || _loc.text.trim().isEmpty) {
      _snack(l.t('error_generic'), _kRed);
      return;
    }
    setState(() => _saving = true);
    final res = await ref.read(fanZoneProvider.notifier).adminCreateEvent(
          title: _title.text.trim(),
          description: _desc.text.trim(),
          location: _loc.text.trim(),
          startsAt: _start,
          capacity: int.tryParse(_cap.text.trim()),
          coverUrl: _cover.text.trim().isEmpty ? null : _cover.text.trim(),
          tag: _tag.text.trim().isEmpty ? null : _tag.text.trim(),
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (res != null) {
      Navigator.pop(context);
      _snack(l.t('publish_success'), _kGreen);
    } else {
      _snack(ref.read(fanZoneProvider).errorMessage ?? l.t('error_generic'),
          _kRed);
    }
  }

  void _snack(String msg, Color bg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(color: Colors.white)),
      backgroundColor: bg,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = _FL.of(context);
    return _AdminSheetShell(
      title: l.t('btn_event'),
      icon: Icons.event_rounded,
      color: _kGreenDeep,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _AdminField(ctrl: _title, label: l.t('f_title')),
          _AdminField(ctrl: _desc, label: l.t('f_desc'), maxLines: 3),
          _AdminField(ctrl: _loc, label: l.t('f_location')),
          // Sélecteur de date/heure
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: l.t('f_start'),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _kLine)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _kLine)),
                suffixIcon: const Icon(Icons.calendar_month_rounded,
                    color: _kGreen, size: 18),
              ),
              child: Text(
                  '${_start.day.toString().padLeft(2, '0')}/'
                  '${_start.month.toString().padLeft(2, '0')}/'
                  '${_start.year} '
                  '${_start.hour.toString().padLeft(2, '0')}:'
                  '${_start.minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(color: _kText, fontSize: 13)),
            ),
          ),
          const SizedBox(height: 12),
          _AdminField(
              ctrl: _cap,
              label: l.t('f_capacity'),
              kb: TextInputType.number),
          _AdminField(ctrl: _cover, label: 'Cover URL'),
          _AdminField(ctrl: _tag, label: 'Tag', hint: 'Fan Walk, Concert…'),
          _AdminSaveButton(
              saving: _saving, color: _kGreenDeep, onPressed: _save),
        ],
      ),
    );
  }
}

// ─── 5. ZONE PAYS (créée après qualification) ───
class _AdminZoneSheet extends ConsumerStatefulWidget {
  const _AdminZoneSheet();
  @override
  ConsumerState<_AdminZoneSheet> createState() => _AdminZoneSheetState();
}

class _AdminZoneSheetState extends ConsumerState<_AdminZoneSheet> {
  final _iso = TextEditingController();
  final _name = TextEditingController();
  final _flag = TextEditingController(text: '🏳️');
  final _accent = TextEditingController();
  bool _qualified = true;
  bool _saving = false;

  @override
  void dispose() {
    _iso.dispose();
    _name.dispose();
    _flag.dispose();
    _accent.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = _FL.of(context);
    final iso = _iso.text.trim().toUpperCase();
    if (iso.length != 2 || _name.text.trim().isEmpty) {
      _snack(l.t('error_generic'), _kRed);
      return;
    }
    setState(() => _saving = true);
    final res = await ref.read(fanZoneProvider.notifier).adminCreateFanZone(
          iso: iso,
          name: _name.text.trim(),
          flag: _flag.text.trim().isEmpty ? '🏳️' : _flag.text.trim(),
          qualified: _qualified,
          accentHex: _accent.text.trim().isEmpty ? null : _accent.text.trim(),
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (res != null) {
      Navigator.pop(context);
      _snack(l.t('publish_success'), _kGreen);
    } else {
      _snack(ref.read(fanZoneProvider).errorMessage ?? l.t('error_generic'),
          _kRed);
    }
  }

  void _snack(String msg, Color bg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(color: Colors.white)),
      backgroundColor: bg,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = _FL.of(context);
    return _AdminSheetShell(
      title: l.t('countries_title'),
      icon: Icons.public_rounded,
      color: _kCyan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Aide : la zone n'est visible des users que si qualified = true
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: _kCyan.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _kCyan.withOpacity(0.25)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded,
                    color: _kCyan, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(l.t('countries_empty_sub'),
                      style: const TextStyle(
                          color: _kMuted, fontSize: 10.5, height: 1.35)),
                ),
              ],
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                  width: 90,
                  child: _AdminField(ctrl: _iso, label: l.t('f_iso'), hint: 'KE')),
              const SizedBox(width: 8),
              Expanded(child: _AdminField(ctrl: _name, label: l.t('f_name'))),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                  width: 90,
                  child: _AdminField(ctrl: _flag, label: l.t('f_flag'))),
              const SizedBox(width: 8),
              Expanded(
                  child:
                      _AdminField(ctrl: _accent, label: l.t('f_accent'), hint: '#006B3F')),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.t('f_qualified'),
                style: const TextStyle(color: _kText, fontSize: 13)),
            value: _qualified,
            activeColor: _kCyan,
            onChanged: (v) => setState(() => _qualified = v),
          ),
          _AdminSaveButton(
              saving: _saving, color: _kCyan, onPressed: _save),
        ],
      ),
    );
  }
}
