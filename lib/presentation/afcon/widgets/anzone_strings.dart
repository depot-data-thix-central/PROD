// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/widgets/fanzone_strings.dart
// 🌍 Traductions Fan Zone (EN · FR · SW · PT · AR) + helpers communs
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

import 'afcon_ui_kit.dart';

extension FanStr on AfcLang {
  String f(String key, {Map<String, String> a = const {}}) => tr(kFanStrings, key, args: a);

  String ago(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return f('ago_now');
    if (diff.inMinutes < 60) return f('ago_min', a: {'n': '${diff.inMinutes}'});
    if (diff.inHours < 24) return f('ago_h', a: {'n': '${diff.inHours}'});
    return f('ago_d', a: {'n': '${diff.inDays}'});
  }
}

void fanSnack(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)), backgroundColor: error ? AfcColors.red : AfcColors.green, behavior: SnackBarBehavior.floating, duration: Duration(seconds: error ? 4 : 2)));
}

/// Drapeau emoji à partir d'un code ISO2 (« ke » → 🇰🇪).
String fanFlag(String? iso) {
  if (iso == null || iso.length != 2) return '🏳️';
  return String.fromCharCodes(iso.toUpperCase().codeUnits.map((c) => 0x1F1E6 + c - 65));
}

const AfcStrings kFanStrings = {
  'en': {
    'title': 'Fan Zone', 'hosts_line': 'Kenya · Tanzania · Uganda', 'tab_home': 'Home', 'tab_countries': 'Spaces', 'tab_predictions': 'Predictions', 'tab_votes': 'Votes', 'tab_events': 'Events',
    'nav_fanzone': 'Fan Zone', 'nav_profile': 'Profile', 'composer_hint': "What's up in the Fan Zone?…", 'btn_photo': 'Photo', 'btn_video': 'Video', 'btn_poll': 'Poll', 'btn_prediction': 'Prediction',
    'btn_challenge': 'Challenge', 'btn_event': 'Event', 'btn_more': 'More', 'btn_highlight': 'Highlight', 'btn_space': 'Space', 'btn_official': 'Official', 'btn_publish': 'Publish', 'posting': 'Publishing…',
    'need_login': 'Sign in to continue', 'write_or_media': 'Write a message or add a media.', 'empty_feed': 'No posts yet', 'empty_feed_sub': 'Be the first supporter to share!',
    'match_day_title': 'Match of the day', 'no_match': 'No match scheduled yet', 'match_predict': 'Predict', 'h_unit': 'H', 'min_unit': 'MIN', 's_unit': 'S',
    'leaderboard_title': 'Fan ranking', 'top3': 'Top 3', 'stories_title': 'Fan stories', 'story_add': 'Add a story', 'story_added': 'Story published', 'express_poll_title': 'Express poll', 'see_all': 'See all',
    'vote_now': 'Vote', 'voted': 'Voted', 'total_votes': '{n} votes', 'ends_in': 'Ends in {t}', 'countries_title': 'Qualified countries', 'zones_title': 'Spaces & communities',
    'countries_empty': 'No space yet', 'countries_empty_sub': 'Spaces are opened by the organisation: qualified countries, clubs and communities.',
    'predictions_title': 'Predictions', 'predictions_empty': 'No prediction published', 'predictions_empty_sub': 'The organisation will open predictions before each match.',
    'votes_title': 'Polls', 'polls_empty': 'No poll running', 'challenges_title': 'Supporter challenges', 'challenges_empty': 'No challenge running', 'participate': 'Take part', 'participated': 'Joined',
    'events_title': 'Events', 'events_empty': 'No event published', 'register': 'Register', 'registered': 'Registered', 'full': 'Full', 'spots_left': '{n} spots left',
    'activities_title': 'More activities', 'act_quiz': 'AFCON quiz', 'act_challenges': 'Challenges', 'act_gallery': 'Gallery', 'act_videos': 'Short videos', 'act_events': 'Upcoming events', 'act_chat': 'Discussion', 'soon': '{name} — coming soon',
    'highlights_title': "Don't miss", 'highlights_empty': 'Nothing published yet', 'read_min': '{n} min', 'open_link': 'Open link',
    'sb_hide': 'Hide column', 'sb_wide': 'Enlarge', 'sb_rest': 'Normal size', 'sb_show': 'Show column',
    'zone_join': 'Join', 'zone_joined': 'Joined', 'zone_members': '{n} members', 'zone_posts': '{n} posts', 'zone_kind_country': 'Country', 'zone_kind_community': 'Community',
    'zone_post_hint': 'Write in {name}…', 'zone_edit': 'Edit space', 'zone_join_to_post': 'Join this space to post and comment.', 'zone_empty': 'No post in this space yet', 'zone_closed': 'Not open yet',
    'gallery_title': 'Gallery', 'videos_title': 'Short videos', 'gallery_empty': 'Nothing here yet',
    'profile_points': 'points', 'profile_posts': 'posts', 'role_admin': 'Administrator', 'role_user': 'Supporter', 'signed_out': 'You are not signed in.',
    'comment_hint': 'Add a comment…', 'no_comments': 'No comments yet', 'share': 'Share', 'delete': 'Delete', 'delete_q': 'Delete this item?', 'cancel': 'Cancel', 'post_deleted': 'Deleted',
    'official_badge': 'OFFICIAL', 'admin_create': 'Create (admin)', 'admin_only': 'Admin only', 'ago_now': 'Just now', 'ago_min': '{n} min ago', 'ago_h': '{n} h ago', 'ago_d': '{n} d ago',
    'publish_success': 'Published!', 'vote_success': 'Vote recorded!', 'reg_success': 'Registration confirmed!', 'part_success': 'You joined the challenge!', 'error_generic': 'Something went wrong',
    'refresh': 'Refresh', 'close': 'Close', 'save': 'Save', 'media_uploading': 'Uploading…', 'media_too_big': 'File too large', 'media_bad_type': 'Unsupported format', 'media_error': 'Upload failed',
    'f_question': 'Question', 'f_options': 'Options (one per line)', 'f_ends': 'Ends at (optional)', 'f_title': 'Title', 'f_home': 'Home team', 'f_away': 'Away team', 'f_scores': 'Score options (one per line)',
    'f_desc': 'Description', 'f_location': 'Location', 'f_start': 'Starts at', 'f_capacity': 'Capacity (optional)', 'f_rules': 'Rules (one per line)', 'f_prize': 'Prize (optional)', 'f_iso': 'Code (ISO2 / slug)',
    'f_name': 'Name', 'f_flag': 'Flag emoji', 'f_qualified': 'Open to users', 'f_accent': 'Accent hex (optional)', 'f_body': 'Text', 'f_pick_photo': 'Choose a photo', 'f_tag': 'Tag', 'f_minutes': 'Reading time (min)',
    'f_link': 'Link (optional)', 'f_kind': 'Type', 'f_cover': 'Cover photo',
  },
  'fr': {
    'title': 'Fan Zone', 'hosts_line': 'Kenya · Tanzanie · Ouganda', 'tab_home': 'Accueil', 'tab_countries': 'Espaces', 'tab_predictions': 'Pronostics', 'tab_votes': 'Votes', 'tab_events': 'Événements',
    'nav_fanzone': 'Fan Zone', 'nav_profile': 'Profil', 'composer_hint': 'Quoi de neuf dans la Fan Zone ?…', 'btn_photo': 'Photo', 'btn_video': 'Vidéo', 'btn_poll': 'Sondage', 'btn_prediction': 'Pronostic',
    'btn_challenge': 'Défi', 'btn_event': 'Événement', 'btn_more': 'Plus', 'btn_highlight': 'À la une', 'btn_space': 'Espace', 'btn_official': 'Officiel', 'btn_publish': 'Publier', 'posting': 'Publication…',
    'need_login': 'Connectez-vous pour continuer', 'write_or_media': 'Écrivez un message ou ajoutez un média.', 'empty_feed': 'Aucun post pour le moment', 'empty_feed_sub': 'Soyez le premier supporter à partager !',
    'match_day_title': 'Match du jour', 'no_match': 'Aucun match programmé', 'match_predict': 'Pronostiquer', 'h_unit': 'H', 'min_unit': 'MIN', 's_unit': 'S',
    'leaderboard_title': 'Classement Fan Zone', 'top3': 'Top 3', 'stories_title': 'Stories Fan Zone', 'story_add': 'Ajouter une story', 'story_added': 'Story publiée', 'express_poll_title': 'Sondage express', 'see_all': 'Voir tout',
    'vote_now': 'Voter', 'voted': 'Voté', 'total_votes': '{n} votes', 'ends_in': 'Finit dans {t}', 'countries_title': 'Pays qualifiés', 'zones_title': 'Espaces & communautés',
    'countries_empty': "Aucun espace pour l'instant", 'countries_empty_sub': "Les espaces sont ouverts par l'organisation : pays qualifiés, clubs et communautés.",
    'predictions_title': 'Pronostics', 'predictions_empty': 'Aucun pronostic publié', 'predictions_empty_sub': "L'organisation ouvrira les pronostics avant chaque match.",
    'votes_title': 'Sondages', 'polls_empty': 'Aucun sondage en cours', 'challenges_title': 'Défis supporters', 'challenges_empty': 'Aucun défi en cours', 'participate': 'Participer', 'participated': 'Inscrit',
    'events_title': 'Événements', 'events_empty': 'Aucun événement publié', 'register': "S'inscrire", 'registered': 'Inscrit', 'full': 'Complet', 'spots_left': '{n} places restantes',
    'activities_title': 'Autres activités', 'act_quiz': 'Quiz CAN', 'act_challenges': 'Défis supporters', 'act_gallery': 'Galerie', 'act_videos': 'Vidéos courtes', 'act_events': 'Événements à venir', 'act_chat': 'Discussion', 'soon': '{name} — bientôt disponible',
    'highlights_title': 'À ne pas manquer', 'highlights_empty': 'Rien de publié pour le moment', 'read_min': '{n} min', 'open_link': 'Ouvrir le lien',
    'sb_hide': 'Masquer la colonne', 'sb_wide': 'Agrandir', 'sb_rest': 'Taille normale', 'sb_show': 'Afficher la colonne',
    'zone_join': 'Rejoindre', 'zone_joined': 'Membre', 'zone_members': '{n} membres', 'zone_posts': '{n} posts', 'zone_kind_country': 'Pays', 'zone_kind_community': 'Communauté',
    'zone_post_hint': 'Écrire dans {name}…', 'zone_edit': "Modifier l'espace", 'zone_join_to_post': 'Rejoignez cet espace pour publier et commenter.', 'zone_empty': "Aucun post dans cet espace pour l'instant", 'zone_closed': 'Pas encore ouvert',
    'gallery_title': 'Galerie', 'videos_title': 'Vidéos courtes', 'gallery_empty': 'Rien ici pour le moment',
    'profile_points': 'points', 'profile_posts': 'posts', 'role_admin': 'Administrateur', 'role_user': 'Supporter', 'signed_out': "Vous n'êtes pas connecté.",
    'comment_hint': 'Ajouter un commentaire…', 'no_comments': 'Aucun commentaire', 'share': 'Partager', 'delete': 'Supprimer', 'delete_q': 'Supprimer cet élément ?', 'cancel': 'Annuler', 'post_deleted': 'Supprimé',
    'official_badge': 'OFFICIEL', 'admin_create': 'Créer (admin)', 'admin_only': 'Admin uniquement', 'ago_now': "À l'instant", 'ago_min': 'Il y a {n} min', 'ago_h': 'Il y a {n} h', 'ago_d': 'Il y a {n} j',
    'publish_success': 'Publié !', 'vote_success': 'Vote enregistré !', 'reg_success': 'Inscription confirmée !', 'part_success': 'Vous avez rejoint le défi !', 'error_generic': 'Une erreur est survenue',
    'refresh': 'Rafraîchir', 'close': 'Fermer', 'save': 'Enregistrer', 'media_uploading': 'Envoi…', 'media_too_big': 'Fichier trop volumineux', 'media_bad_type': 'Format non supporté', 'media_error': "Échec de l'envoi",
    'f_question': 'Question', 'f_options': 'Options (une par ligne)', 'f_ends': 'Fin (optionnel)', 'f_title': 'Titre', 'f_home': 'Équipe domicile', 'f_away': 'Équipe extérieur', 'f_scores': 'Options de score (une par ligne)',
    'f_desc': 'Description', 'f_location': 'Lieu', 'f_start': 'Début', 'f_capacity': 'Capacité (optionnel)', 'f_rules': 'Règles (une par ligne)', 'f_prize': 'Lot (optionnel)', 'f_iso': 'Code (ISO2 / identifiant)',
    'f_name': 'Nom', 'f_flag': 'Drapeau (emoji)', 'f_qualified': 'Ouvert aux utilisateurs', 'f_accent': 'Couleur hex (optionnel)', 'f_body': 'Texte', 'f_pick_photo': 'Choisir une photo', 'f_tag': 'Tag', 'f_minutes': 'Temps de lecture (min)',
    'f_link': 'Lien (optionnel)', 'f_kind': 'Type', 'f_cover': 'Photo de couverture',
  },
  'sw': {
    'title': 'Eneo la Mashabiki', 'hosts_line': 'Kenya · Tanzania · Uganda', 'tab_home': 'Mwanzo', 'tab_countries': 'Maeneo', 'tab_predictions': 'Utabiri', 'tab_votes': 'Kura', 'tab_events': 'Matukio',
    'nav_fanzone': 'Mashabiki', 'nav_profile': 'Wasifu', 'composer_hint': 'Nini kipya kwenye Eneo la Mashabiki?…', 'btn_photo': 'Picha', 'btn_video': 'Video', 'btn_poll': 'Kura', 'btn_prediction': 'Utabiri',
    'btn_challenge': 'Changamoto', 'btn_event': 'Tukio', 'btn_more': 'Zaidi', 'btn_highlight': 'Habari kuu', 'btn_space': 'Eneo', 'btn_official': 'Rasmi', 'btn_publish': 'Chapisha', 'posting': 'Inachapisha…',
    'need_login': 'Ingia ili kuendelea', 'write_or_media': 'Andika ujumbe au ongeza picha/video.', 'empty_feed': 'Hakuna machapisho bado', 'empty_feed_sub': 'Kuwa mshabiki wa kwanza kushiriki!',
    'match_day_title': 'Mechi ya leo', 'no_match': 'Hakuna mechi iliyopangwa', 'match_predict': 'Tabiri', 'h_unit': 'SAA', 'min_unit': 'DK', 's_unit': 'SEK',
    'leaderboard_title': 'Orodha ya mashabiki', 'top3': 'Bora 3', 'stories_title': 'Hadithi za mashabiki', 'story_add': 'Ongeza hadithi', 'story_added': 'Hadithi imechapishwa', 'express_poll_title': 'Kura ya haraka', 'see_all': 'Tazama yote',
    'vote_now': 'Piga kura', 'voted': 'Umepiga kura', 'total_votes': 'Kura {n}', 'ends_in': 'Inaisha baada ya {t}', 'countries_title': 'Nchi zilizofuzu', 'zones_title': 'Maeneo na jumuiya',
    'countries_empty': 'Hakuna eneo bado', 'countries_empty_sub': 'Maeneo hufunguliwa na shirika: nchi zilizofuzu, klabu na jumuiya.',
    'predictions_title': 'Utabiri', 'predictions_empty': 'Hakuna utabiri uliochapishwa', 'predictions_empty_sub': 'Shirika litafungua utabiri kabla ya kila mechi.',
    'votes_title': 'Kura', 'polls_empty': 'Hakuna kura inayoendelea', 'challenges_title': 'Changamoto za mashabiki', 'challenges_empty': 'Hakuna changamoto', 'participate': 'Shiriki', 'participated': 'Umejiunga',
    'events_title': 'Matukio', 'events_empty': 'Hakuna tukio', 'register': 'Jiandikishe', 'registered': 'Umejiandikisha', 'full': 'Imejaa', 'spots_left': 'Nafasi {n} zimebaki',
    'activities_title': 'Shughuli zaidi', 'act_quiz': 'Maswali AFCON', 'act_challenges': 'Changamoto', 'act_gallery': 'Picha', 'act_videos': 'Video fupi', 'act_events': 'Matukio yajayo', 'act_chat': 'Gumzo', 'soon': '{name} — inakuja hivi karibuni',
    'highlights_title': 'Usikose', 'highlights_empty': 'Hakuna kilichochapishwa', 'read_min': 'dk {n}', 'open_link': 'Fungua kiungo',
    'sb_hide': 'Ficha safu', 'sb_wide': 'Kuza', 'sb_rest': 'Ukubwa wa kawaida', 'sb_show': 'Onyesha safu',
    'zone_join': 'Jiunge', 'zone_joined': 'Mwanachama', 'zone_members': 'Wanachama {n}', 'zone_posts': 'Machapisho {n}', 'zone_kind_country': 'Nchi', 'zone_kind_community': 'Jumuiya',
    'zone_post_hint': 'Andika katika {name}…', 'zone_edit': 'Hariri eneo', 'zone_join_to_post': 'Jiunge na eneo hili ili uchapishe na kutoa maoni.', 'zone_empty': 'Hakuna chapisho bado', 'zone_closed': 'Bado halijafunguliwa',
    'gallery_title': 'Picha', 'videos_title': 'Video fupi', 'gallery_empty': 'Hakuna kitu bado',
    'profile_points': 'pointi', 'profile_posts': 'machapisho', 'role_admin': 'Msimamizi', 'role_user': 'Mshabiki', 'signed_out': 'Hujaingia.',
    'comment_hint': 'Ongeza maoni…', 'no_comments': 'Hakuna maoni', 'share': 'Shiriki', 'delete': 'Futa', 'delete_q': 'Futa hiki?', 'cancel': 'Ghairi', 'post_deleted': 'Imefutwa',
    'official_badge': 'RASMI', 'admin_create': 'Unda (msimamizi)', 'admin_only': 'Msimamizi pekee', 'ago_now': 'Sasa hivi', 'ago_min': 'Dakika {n} zilizopita', 'ago_h': 'Saa {n} zilizopita', 'ago_d': 'Siku {n} zilizopita',
    'publish_success': 'Imechapishwa!', 'vote_success': 'Kura imehifadhiwa!', 'reg_success': 'Usajili umethibitishwa!', 'part_success': 'Umejiunga na changamoto!', 'error_generic': 'Hitilafu imetokea',
    'refresh': 'Onyesha upya', 'close': 'Funga', 'save': 'Hifadhi', 'media_uploading': 'Inapakia…', 'media_too_big': 'Faili ni kubwa mno', 'media_bad_type': 'Muundo haukubaliki', 'media_error': 'Imeshindwa kupakia',
  },
  'pt': {
    'title': 'Fan Zone', 'hosts_line': 'Quénia · Tanzânia · Uganda', 'tab_home': 'Início', 'tab_countries': 'Espaços', 'tab_predictions': 'Prognósticos', 'tab_votes': 'Votos', 'tab_events': 'Eventos',
    'nav_fanzone': 'Fan Zone', 'nav_profile': 'Perfil', 'composer_hint': 'O que há de novo na Fan Zone?…', 'btn_photo': 'Foto', 'btn_video': 'Vídeo', 'btn_poll': 'Sondagem', 'btn_prediction': 'Prognóstico',
    'btn_challenge': 'Desafio', 'btn_event': 'Evento', 'btn_more': 'Mais', 'btn_highlight': 'Destaque', 'btn_space': 'Espaço', 'btn_official': 'Oficial', 'btn_publish': 'Publicar', 'posting': 'A publicar…',
    'need_login': 'Inicie sessão para continuar', 'write_or_media': 'Escreva uma mensagem ou adicione um média.', 'empty_feed': 'Ainda sem publicações', 'empty_feed_sub': 'Seja o primeiro adepto a partilhar!',
    'match_day_title': 'Jogo do dia', 'no_match': 'Sem jogo agendado', 'match_predict': 'Prever', 'h_unit': 'H', 'min_unit': 'MIN', 's_unit': 'S',
    'leaderboard_title': 'Ranking de adeptos', 'top3': 'Top 3', 'stories_title': 'Stories de adeptos', 'story_add': 'Adicionar story', 'story_added': 'Story publicada', 'express_poll_title': 'Sondagem expressa', 'see_all': 'Ver tudo',
    'vote_now': 'Votar', 'voted': 'Votado', 'total_votes': '{n} votos', 'ends_in': 'Termina em {t}', 'countries_title': 'Países qualificados', 'zones_title': 'Espaços e comunidades',
    'countries_empty': 'Ainda sem espaços', 'countries_empty_sub': 'Os espaços são abertos pela organização: países qualificados, clubes e comunidades.',
    'predictions_title': 'Prognósticos', 'predictions_empty': 'Sem prognósticos publicados', 'predictions_empty_sub': 'A organização abrirá prognósticos antes de cada jogo.',
    'votes_title': 'Sondagens', 'polls_empty': 'Sem sondagem em curso', 'challenges_title': 'Desafios de adeptos', 'challenges_empty': 'Sem desafio em curso', 'participate': 'Participar', 'participated': 'Inscrito',
    'events_title': 'Eventos', 'events_empty': 'Sem eventos publicados', 'register': 'Inscrever', 'registered': 'Inscrito', 'full': 'Lotado', 'spots_left': '{n} vagas restantes',
    'activities_title': 'Mais atividades', 'act_quiz': 'Quiz CAN', 'act_challenges': 'Desafios', 'act_gallery': 'Galeria', 'act_videos': 'Vídeos curtos', 'act_events': 'Próximos eventos', 'act_chat': 'Conversa', 'soon': '{name} — em breve',
    'highlights_title': 'Não perca', 'highlights_empty': 'Nada publicado ainda', 'read_min': '{n} min', 'open_link': 'Abrir ligação',
    'sb_hide': 'Ocultar coluna', 'sb_wide': 'Ampliar', 'sb_rest': 'Tamanho normal', 'sb_show': 'Mostrar coluna',
    'zone_join': 'Entrar', 'zone_joined': 'Membro', 'zone_members': '{n} membros', 'zone_posts': '{n} publicações', 'zone_kind_country': 'País', 'zone_kind_community': 'Comunidade',
    'zone_post_hint': 'Escrever em {name}…', 'zone_edit': 'Editar espaço', 'zone_join_to_post': 'Entre neste espaço para publicar e comentar.', 'zone_empty': 'Sem publicações neste espaço', 'zone_closed': 'Ainda não aberto',
    'gallery_title': 'Galeria', 'videos_title': 'Vídeos curtos', 'gallery_empty': 'Nada aqui ainda',
    'profile_points': 'pontos', 'profile_posts': 'publicações', 'role_admin': 'Administrador', 'role_user': 'Adepto', 'signed_out': 'Não tem sessão iniciada.',
    'comment_hint': 'Adicionar comentário…', 'no_comments': 'Sem comentários', 'share': 'Partilhar', 'delete': 'Eliminar', 'delete_q': 'Eliminar este item?', 'cancel': 'Cancelar', 'post_deleted': 'Eliminado',
    'official_badge': 'OFICIAL', 'admin_create': 'Criar (admin)', 'admin_only': 'Apenas admin', 'ago_now': 'Agora mesmo', 'ago_min': 'Há {n} min', 'ago_h': 'Há {n} h', 'ago_d': 'Há {n} d',
    'publish_success': 'Publicado!', 'vote_success': 'Voto registado!', 'reg_success': 'Inscrição confirmada!', 'part_success': 'Entrou no desafio!', 'error_generic': 'Ocorreu um erro',
    'refresh': 'Atualizar', 'close': 'Fechar', 'save': 'Guardar', 'media_uploading': 'A enviar…', 'media_too_big': 'Ficheiro demasiado grande', 'media_bad_type': 'Formato não suportado', 'media_error': 'Falha no envio',
  },
  'ar': {
    'title': 'منطقة المشجعين', 'hosts_line': 'كينيا · تنزانيا · أوغندا', 'tab_home': 'الرئيسية', 'tab_countries': 'المساحات', 'tab_predictions': 'التوقعات', 'tab_votes': 'التصويت', 'tab_events': 'الفعاليات',
    'nav_fanzone': 'المشجعون', 'nav_profile': 'الملف', 'composer_hint': 'ما الجديد في منطقة المشجعين؟…', 'btn_photo': 'صورة', 'btn_video': 'فيديو', 'btn_poll': 'استطلاع', 'btn_prediction': 'توقع',
    'btn_challenge': 'تحدي', 'btn_event': 'فعالية', 'btn_more': 'المزيد', 'btn_highlight': 'مميز', 'btn_space': 'مساحة', 'btn_official': 'رسمي', 'btn_publish': 'نشر', 'posting': 'جارٍ النشر…',
    'need_login': 'سجّل الدخول للمتابعة', 'write_or_media': 'اكتب رسالة أو أضف وسائط.', 'empty_feed': 'لا توجد منشورات بعد', 'empty_feed_sub': 'كن أول مشجع يشارك!',
    'match_day_title': 'مباراة اليوم', 'no_match': 'لا توجد مباراة مجدولة', 'match_predict': 'توقّع', 'h_unit': 'س', 'min_unit': 'د', 's_unit': 'ث',
    'leaderboard_title': 'ترتيب المشجعين', 'top3': 'الأفضل 3', 'stories_title': 'قصص المشجعين', 'story_add': 'أضف قصة', 'story_added': 'تم نشر القصة', 'express_poll_title': 'استطلاع سريع', 'see_all': 'عرض الكل',
    'vote_now': 'صوّت', 'voted': 'صوّت', 'total_votes': '{n} صوت', 'ends_in': 'ينتهي خلال {t}', 'countries_title': 'البلدان المتأهلة', 'zones_title': 'المساحات والمجتمعات',
    'countries_empty': 'لا توجد مساحات بعد', 'countries_empty_sub': 'تُفتح المساحات من قِبل المنظمة: البلدان المتأهلة والأندية والمجتمعات.',
    'predictions_title': 'التوقعات', 'predictions_empty': 'لا توجد توقعات منشورة', 'predictions_empty_sub': 'ستفتح المنظمة التوقعات قبل كل مباراة.',
    'votes_title': 'الاستطلاعات', 'polls_empty': 'لا يوجد استطلاع جارٍ', 'challenges_title': 'تحديات المشجعين', 'challenges_empty': 'لا يوجد تحدٍّ جارٍ', 'participate': 'شارك', 'participated': 'منضم',
    'events_title': 'الفعاليات', 'events_empty': 'لا توجد فعاليات', 'register': 'سجّل', 'registered': 'مسجّل', 'full': 'ممتلئ', 'spots_left': '{n} مقاعد متبقية',
    'activities_title': 'أنشطة أخرى', 'act_quiz': 'اختبار البطولة', 'act_challenges': 'التحديات', 'act_gallery': 'المعرض', 'act_videos': 'فيديوهات قصيرة', 'act_events': 'فعاليات قادمة', 'act_chat': 'نقاش', 'soon': '{name} — قريبًا',
    'highlights_title': 'لا تفوّت', 'highlights_empty': 'لا شيء منشور بعد', 'read_min': '{n} د', 'open_link': 'فتح الرابط',
    'sb_hide': 'إخفاء العمود', 'sb_wide': 'تكبير', 'sb_rest': 'الحجم العادي', 'sb_show': 'إظهار العمود',
    'zone_join': 'انضم', 'zone_joined': 'عضو', 'zone_members': '{n} عضو', 'zone_posts': '{n} منشور', 'zone_kind_country': 'بلد', 'zone_kind_community': 'مجتمع',
    'zone_post_hint': 'اكتب في {name}…', 'zone_edit': 'تعديل المساحة', 'zone_join_to_post': 'انضم إلى هذه المساحة للنشر والتعليق.', 'zone_empty': 'لا توجد منشورات في هذه المساحة', 'zone_closed': 'غير مفتوحة بعد',
    'gallery_title': 'المعرض', 'videos_title': 'فيديوهات قصيرة', 'gallery_empty': 'لا شيء هنا بعد',
    'profile_points': 'نقطة', 'profile_posts': 'منشور', 'role_admin': 'مسؤول', 'role_user': 'مشجع', 'signed_out': 'لم تسجّل الدخول.',
    'comment_hint': 'أضف تعليقًا…', 'no_comments': 'لا توجد تعليقات', 'share': 'مشاركة', 'delete': 'حذف', 'delete_q': 'حذف هذا العنصر؟', 'cancel': 'إلغاء', 'post_deleted': 'تم الحذف',
    'official_badge': 'رسمي', 'admin_create': 'إنشاء (مسؤول)', 'admin_only': 'للمسؤول فقط', 'ago_now': 'الآن', 'ago_min': 'منذ {n} دقيقة', 'ago_h': 'منذ {n} ساعة', 'ago_d': 'منذ {n} يوم',
    'publish_success': 'تم النشر!', 'vote_success': 'تم تسجيل الصوت!', 'reg_success': 'تم تأكيد التسجيل!', 'part_success': 'انضممت إلى التحدي!', 'error_generic': 'حدث خطأ ما',
    'refresh': 'تحديث', 'close': 'إغلاق', 'save': 'حفظ', 'media_uploading': 'جارٍ الرفع…', 'media_too_big': 'الملف كبير جدًا', 'media_bad_type': 'صيغة غير مدعومة', 'media_error': 'فشل الرفع',
  },
};
