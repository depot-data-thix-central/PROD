// lib/presentation/mon_pays/africa/africa_i18n.dart
//
// AFRIQUE DÉCOUVERTE v9 — Traductions : fr · en · sw · ar
// La langue suit le SYSTÈME (repli : français).
// Usage : af('cle')  ·  af('cle', {'c': 'Rwanda'})  ·  afOr('cle', 'repli')

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

const List<String> kAfLangs = ['fr', 'en', 'sw', 'ar'];

String afLang() {
  final code = WidgetsBinding.instance.platformDispatcher.locale.languageCode.toLowerCase();
  return kAfLangs.contains(code) ? code : 'fr';
}

bool afIsAr() => afLang() == 'ar';

TextDirection afDir() => afIsAr() ? TextDirection.rtl : TextDirection.ltr;

/// Enveloppe une page pour appliquer le sens de lecture (arabe = RTL).
Widget afDirection(Widget child) => Directionality(textDirection: afDir(), child: child);

String af(String key, [Map<String, String>? p]) {
  final row = _d[key];
  if (row == null) return key;
  var s = row[kAfLangs.indexOf(afLang())];
  if (p != null) {
    p.forEach((k, v) => s = s.replaceAll('{$k}', v));
  }
  return s;
}

String afOr(String key, String fallback) => _d.containsKey(key) ? af(key) : fallback;

/// « Nord » → « Afrique du Nord » / « North Africa » / …
String afRegion(String r) => afOr('reg_$r', 'Afrique $r');

/// « Nord » → « Nord » / « North » / « Kaskazini » / « الشمال »
String afRegionShort(String r) => afOr('regs_$r', r);

/// Date courte selon la langue système (repli si les données locales manquent).
String afDate(DateTime d) {
  const tags = {'fr': 'fr_FR', 'en': 'en_US', 'sw': 'sw_KE', 'ar': 'ar'};
  try {
    return DateFormat('dd MMM yyyy', tags[afLang()]).format(d).toUpperCase();
  } catch (_) {
    return DateFormat('dd MMM yyyy').format(d).toUpperCase();
  }
}

// ordre : fr, en, sw, ar
const Map<String, List<String>> _d = {
  // ── Général ──
  'soon': ['Bientôt disponible', 'Coming soon', 'Inapatikana hivi karibuni', 'قريبًا'],
  'nav_fail': ['Navigation impossible', 'Navigation failed', 'Imeshindwa kufungua', 'تعذّر الانتقال'],
  'publish': ['Publier', 'Publish', 'Chapisha', 'نشر'],
  'add': ['Ajouter', 'Add', 'Ongeza', 'إضافة'],
  'retry': ['Réessayer', 'Retry', 'Jaribu tena', 'إعادة المحاولة'],
  'load_err': ['Erreur de chargement', 'Loading error', 'Hitilafu ya kupakia', 'خطأ في التحميل'],
  'load_err_news': ['Erreur de chargement des actualités', 'Error loading news', 'Hitilafu ya kupakia habari', 'خطأ في تحميل الأخبار'],
  'see_more': ['Voir plus', 'See more', 'Ona zaidi', 'عرض المزيد'],
  'none_pub': ['Aucun contenu publié pour le moment.', 'No content published yet.', 'Hakuna maudhui yaliyochapishwa bado.', 'لا يوجد محتوى منشور حاليًا.'],
  'pop': ['Population', 'Population', 'Idadi ya watu', 'السكان'],
  'cap': ['Capitale', 'Capital', 'Mji mkuu', 'العاصمة'],
  'langs': ['Langues', 'Languages', 'Lugha', 'اللغات'],
  'cap_of': ['Capitale : {c}', 'Capital: {c}', 'Mji mkuu: {c}', 'العاصمة: {c}'],
  'admin_tip': ['Espace Admin', 'Admin area', 'Eneo la msimamizi', 'منطقة المسؤول'],
  'admin_pub_for': ['Publier pour {c}', 'Publish for {c}', 'Chapisha kwa {c}', 'النشر لـ {c}'],
  'admin_pub_africa': ['Publier du contenu Africa', 'Publish Africa content', 'Chapisha maudhui ya Afrika', 'نشر محتوى أفريقي'],
  'admin_drc': ['Espace admin RDC', 'DRC admin area', 'Eneo la msimamizi wa DRC', 'منطقة إدارة الكونغو الديمقراطية'],

  // ── Régions ──
  'reg_Nord': ['Afrique du Nord', 'North Africa', 'Afrika Kaskazini', 'شمال أفريقيا'],
  'reg_Ouest': ["Afrique de l'Ouest", 'West Africa', 'Afrika Magharibi', 'غرب أفريقيا'],
  'reg_Centre': ['Afrique centrale', 'Central Africa', 'Afrika ya Kati', 'وسط أفريقيا'],
  'reg_Est': ["Afrique de l'Est", 'East Africa', 'Afrika Mashariki', 'شرق أفريقيا'],
  'reg_Sud': ['Afrique australe', 'Southern Africa', 'Afrika Kusini', 'جنوب أفريقيا'],
  'regs_Nord': ['Nord', 'North', 'Kaskazini', 'الشمال'],
  'regs_Ouest': ['Ouest', 'West', 'Magharibi', 'الغرب'],
  'regs_Centre': ['Centre', 'Central', 'Kati', 'الوسط'],
  'regs_Est': ['Est', 'East', 'Mashariki', 'الشرق'],
  'regs_Sud': ['Sud', 'South', 'Kusini', 'الجنوب'],

  // ── Page pays ──
  'explore_c': ['Explorez {c}', 'Explore {c}', 'Gundua {c}', 'اكتشف {c}'],
  'inst': ['Institutions', 'Institutions', 'Taasisi', 'المؤسسات'],
  'inst_Présidence': ['Présidence', 'Presidency', 'Urais', 'الرئاسة'],
  'inst_Gouvernement': ['Gouvernement', 'Government', 'Serikali', 'الحكومة'],
  'inst_Parlement': ['Parlement', 'Parliament', 'Bunge', 'البرلمان'],
  'inst_Ministères': ['Ministères', 'Ministries', 'Wizara', 'الوزارات'],
  'inst_Entreprises': ['Entreprises', 'Companies', 'Makampuni', 'الشركات'],
  'inst_Sécurité': ['Sécurité', 'Security', 'Usalama', 'الأمن'],
  'videos': ['Vidéos', 'Videos', 'Video', 'فيديو'],
  'documents': ['Documents', 'Documents', 'Hati', 'وثائق'],
  'laws': ['Lois', 'Laws', 'Sheria', 'القوانين'],
  'participate': ['Participer', 'Participate', 'Shiriki', 'شارك'],
  'videos_title': ['Vidéos & Reportages', 'Videos & Reports', 'Video na Ripoti', 'فيديوهات وتقارير'],
  'docs_title': ['Documents & infos', 'Documents & info', 'Hati na taarifa', 'وثائق ومعلومات'],
  'wanted': ['Personne recherchée', 'Wanted person', 'Mtu anayetafutwa', 'شخص مطلوب'],
  'wanted_sub': ['Avis de recherche officiels', 'Official wanted notices', 'Matangazo rasmi ya kutafutwa', 'إشعارات بحث رسمية'],
  'wanted_title': ['Personnes recherchées • {c}', 'Wanted persons • {c}', 'Watu wanaotafutwa • {c}', 'أشخاص مطلوبون • {c}'],
  'wanted_badge': ['RECHERCHÉ', 'WANTED', 'ANAYETAFUTWA', 'مطلوب'],
  'wanted_none': ['Aucun avis de recherche en cours', 'No active wanted notices', 'Hakuna tangazo la kutafutwa kwa sasa', 'لا توجد إشعارات بحث حالية'],
  'wanted_admin': ['Utilisez « Ajouter » (type Info, étiquette : RECHERCHÉ).', 'Use “Add” (type Info, tag: RECHERCHÉ).', 'Tumia “Ongeza” (aina Info, lebo: RECHERCHÉ).', 'استخدم «إضافة» (النوع Info، الوسم: RECHERCHÉ).'],
  'wanted_user': ['Les avis officiels publiés apparaîtront ici.', 'Published official notices will appear here.', 'Matangazo rasmi yaliyochapishwa yataonekana hapa.', 'ستظهر هنا الإشعارات الرسمية المنشورة.'],
  'auth': ['Les Hautes Autorités', 'High Authorities', 'Viongozi Wakuu', 'كبار المسؤولين'],
  'auth_sub': ['Par ordre protocolaire', 'In protocol order', 'Kwa mpangilio wa itifaki', 'حسب الترتيب البروتوكولي'],
  'directory': ['Annuaire', 'Directory', 'Orodha', 'الدليل'],
  'auth_none': ['Aucune autorité enregistrée', 'No authority registered', 'Hakuna kiongozi aliyesajiliwa', 'لا يوجد مسؤولون مسجّلون'],
  'head_state': ["CHEF DE L'ÉTAT", 'HEAD OF STATE', 'MKUU WA NCHI', 'رئيس الدولة'],
  'head_drc': ['PRÉSIDENT DE LA RÉPUBLIQUE', 'PRESIDENT OF THE REPUBLIC', 'RAIS WA JAMHURI', 'رئيس الجمهورية'],
  'high_auth': ['HAUTE AUTORITÉ', 'HIGH AUTHORITY', 'KIONGOZI MKUU', 'مسؤول رفيع'],
  'news': ['À la Une', 'Headlines', 'Habari Kuu', 'الأخبار الرئيسية'],
  'read_all': ['Tout lire', 'Read all', 'Soma yote', 'قراءة الكل'],
  'news_none': ['Aucune actualité disponible', 'No news available', 'Hakuna habari', 'لا توجد أخبار'],
  'prov': ['Découpage Territorial', 'Territorial Divisions', 'Mgawanyo wa Maeneo', 'التقسيم الإقليمي'],
  'map': ['Carte', 'Map', 'Ramani', 'الخريطة'],
  'prov_none': ['Aucune province disponible', 'No province available', 'Hakuna mkoa', 'لا توجد مقاطعات'],
  'pride': ['Fierté de la Nation', 'Pride of the Nation', 'Fahari ya Taifa', 'فخر الأمة'],
  'pride_sub': ['Ils bâtissent leur pays au quotidien par leur excellence.', 'They build their country every day through excellence.', 'Wanajenga nchi yao kila siku kwa ubora wao.', 'يبنون وطنهم كل يوم بتميّزهم.'],
  'all_profiles': ['Tous les profils', 'All profiles', 'Wasifu wote', 'كل الملفات'],
  'profile_none': ['Aucun profil pour le moment', 'No profile yet', 'Hakuna wasifu bado', 'لا توجد ملفات حاليًا'],
  'hist': ['Figures historiques', 'Historical figures', 'Watu mashuhuri wa kihistoria', 'شخصيات تاريخية'],
  'hist_sub': ["Ceux qui ont façonné l'histoire de la nation.", 'Those who shaped the nation’s history.', 'Waliounda historia ya taifa.', 'الذين صنعوا تاريخ الأمة.'],
  'explore': ['Explorer', 'Explore', 'Chunguza', 'استكشاف'],
  'hist_none': ['Aucune figure historique', 'No historical figure', 'Hakuna mtu wa kihistoria', 'لا توجد شخصيات تاريخية'],
  'moments': ['Temps forts', 'Highlights', 'Matukio Muhimu', 'أبرز الأحداث'],
  'wonders': ['Merveilles', 'Wonders', 'Maajabu', 'عجائب'],
  'cultures': ['Cultures & Traditions', 'Cultures & Traditions', 'Tamaduni na Mila', 'ثقافات وتقاليد'],
  'languages': ['Langues', 'Languages', 'Lugha', 'اللغات'],
  'peoples': ['Peuples & Communautés', 'Peoples & Communities', 'Watu na Jamii', 'شعوب ومجتمعات'],
  'figures': ['Figures emblématiques', 'Iconic figures', 'Watu mashuhuri', 'شخصيات بارزة'],
  'fig_none': ['Aucune figure publiée.', 'No figure published.', 'Hakuna mtu aliyechapishwa.', 'لا توجد شخصيات منشورة.'],
  'soon_card': [
    "Le contenu de {c} (autorités, actualités, provinces, figures…) est en cours d'enrichissement.",
    'Content for {c} (authorities, news, provinces, figures…) is being expanded.',
    'Maudhui ya {c} (viongozi, habari, mikoa, watu mashuhuri…) yanaongezwa.',
    'يجري إثراء محتوى {c} (المسؤولون، الأخبار، المقاطعات، الشخصيات…).'
  ],
  'inst_auth_title': ['Institutions & Autorités • {c}', 'Institutions & Authorities • {c}', 'Taasisi na Viongozi • {c}', 'المؤسسات والسلطات • {c}'],
  'inst_empty_admin': ['Rien de publié. Utilisez « Ajouter » (type Autorité).', 'Nothing published. Use “Add” (type Authority).', 'Hakuna kilichochapishwa. Tumia “Ongeza” (aina Autorité).', 'لا يوجد محتوى. استخدم «إضافة» (النوع Autorité).'],
  'inst_empty_user': ['Le contenu arrive bientôt.', 'Content is coming soon.', 'Maudhui yanakuja hivi karibuni.', 'المحتوى قادم قريبًا.'],
  'cat_empty_admin': ['Rien de publié. Utilisez « Ajouter » (type Institution, étiquette : {t}).', 'Nothing published. Use “Add” (type Institution, tag: {t}).', 'Hakuna kilichochapishwa. Tumia “Ongeza” (aina Institution, lebo: {t}).', 'لا يوجد محتوى. استخدم «إضافة» (النوع Institution، الوسم: {t}).'],
  'cat_empty_user': ['Le contenu « {t} » arrive bientôt.', 'The “{t}” content is coming soon.', 'Maudhui ya “{t}” yanakuja hivi karibuni.', 'محتوى «{t}» قادم قريبًا.'],

  // ── Accueil Afrique ──
  'hero_kicker': ['PLATEFORME PANAFRICAINE', 'PAN-AFRICAN PLATFORM', 'JUKWAA LA KIAFRIKA', 'منصة أفريقية جامعة'],
  'hero_title': ["Découvrez l'Afrique\nautrement", 'Discover Africa\nin a new way', 'Gundua Afrika\nkwa njia mpya', 'اكتشف أفريقيا\nبطريقة مختلفة'],
  'hero_desc': [
    'Les pays du continent, leurs cultures, leurs institutions et leurs opportunités.',
    'The continent’s countries, their cultures, institutions and opportunities.',
    'Nchi za bara, tamaduni zao, taasisi zao na fursa zao.',
    'دول القارة وثقافاتها ومؤسساتها وفرصها.'
  ],
  'hero_cta': ['Explorer les pays', 'Explore countries', 'Chunguza nchi', 'استكشف الدول'],
  'search_ph': ['Rechercher un pays, une capitale…', 'Search a country or capital…', 'Tafuta nchi au mji mkuu…', 'ابحث عن دولة أو عاصمة…'],
  'countries_title': ['Explorer les {n} pays', 'Explore the {n} countries', 'Gundua nchi {n}', 'استكشف {n} دولة'],
  'countries_sub': ["Ouvrez la page d'un pays : culture, institutions, actualités", 'Open a country page: culture, institutions, news', 'Fungua ukurasa wa nchi: utamaduni, taasisi, habari', 'افتح صفحة دولة: الثقافة، المؤسسات، الأخبار'],
  'search': ['Rechercher', 'Search', 'Tafuta', 'بحث'],
  'all': ['Tous', 'All', 'Zote', 'الكل'],
  'show_all': ['Afficher les {n} pays', 'Show all {n} countries', 'Onyesha nchi zote {n}', 'عرض الدول الـ {n}'],
  'collapse': ['Réduire', 'Collapse', 'Punguza', 'تقليص'],
  'featured': ['PAYS À LA UNE', 'FEATURED COUNTRY', 'NCHI MAARUFU', 'دولة مميزة'],
  'cats_title': ['Explorer par catégories', 'Explore by category', 'Gundua kwa kategoria', 'استكشف حسب الفئة'],
  'cats_sub': ["Six portes d'entrée vers l'Afrique", 'Six gateways to Africa', 'Milango sita ya kuingia Afrika', 'ست بوابات إلى أفريقيا'],
  'cat1': ['Culture & Patrimoine', 'Culture & Heritage', 'Utamaduni na Urithi', 'الثقافة والتراث'],
  'cat1s': ['Traditions, langues, peuples', 'Traditions, languages, peoples', 'Mila, lugha, watu', 'التقاليد واللغات والشعوب'],
  'cat2': ['Tourisme & Destinations', 'Tourism & Destinations', 'Utalii na Maeneo', 'السياحة والوجهات'],
  'cat2s': ['Sites, reportages, événements', 'Sites, reports, events', 'Maeneo, ripoti, matukio', 'مواقع وتقارير وفعاليات'],
  'cat3': ['Économie & Investissement', 'Economy & Investment', 'Uchumi na Uwekezaji', 'الاقتصاد والاستثمار'],
  'cat3s': ['Secteurs et opportunités', 'Sectors and opportunities', 'Sekta na fursa', 'قطاعات وفرص'],
  'cat4': ['Institutions', 'Institutions', 'Taasisi', 'المؤسسات'],
  'cat4s': ['Gouvernance et autorités', 'Governance and authorities', 'Utawala na viongozi', 'الحوكمة والسلطات'],
  'cat5': ['Actualités', 'News', 'Habari', 'الأخبار'],
  'cat5s': ['Ce qui marque le temps', 'What marks the times', 'Yanayoashiria wakati', 'ما يميّز هذا الزمن'],
  'cat6': ['Histoire & Civilisations', 'History & Civilisations', 'Historia na Ustaarabu', 'التاريخ والحضارات'],
  'cat6s': ['Figures et grands moments', 'Figures and great moments', 'Watu na matukio makubwa', 'شخصيات ولحظات كبرى'],
  'cat_empty': ['Aucun contenu publié dans cette catégorie pour le moment.', 'No content published in this category yet.', 'Hakuna maudhui katika kategoria hii bado.', 'لا يوجد محتوى منشور في هذه الفئة حاليًا.'],
  'disc': ['Découvertes à la une', 'Featured discoveries', 'Ugunduzi Maarufu', 'اكتشافات مميزة'],
  'disc_sub': ['Sélection éditoriale de la rédaction', 'Editorial selection', 'Uchaguzi wa wahariri', 'اختيار هيئة التحرير'],
  'disc_none': ['Aucune découverte publiée.', 'No discovery published.', 'Hakuna ugunduzi uliochapishwa.', 'لا توجد اكتشافات منشورة.'],
  'svc': ['Services & outils', 'Services & tools', 'Huduma na zana', 'خدمات وأدوات'],
  'afcon_sub': ["L'Afrique vibre au rythme du football africain", 'Africa vibrates to the rhythm of African football', 'Afrika inatikisika kwa mdundo wa soka la Afrika', 'أفريقيا تنبض على إيقاع كرة القدم الأفريقية'],
  'afcon_soon': ['Hub CAN 2027 : bientôt branché ici', 'AFCON 2027 hub: coming here soon', 'Kituo cha AFCON 2027: kinakuja hapa hivi karibuni', 'مركز كأس أمم أفريقيا 2027: قريبًا هنا'],
  'travel': ['Préparez votre voyage', 'Plan your trip', 'Andaa safari yako', 'جهّز رحلتك'],
  'all_services': ['Tous les services', 'All services', 'Huduma zote', 'كل الخدمات'],
  'africa_day': ["Journée de l'Afrique • 25 mai", 'Africa Day • 25 May', 'Siku ya Afrika • 25 Mei', 'يوم أفريقيا • 25 مايو'],
  'n_countries': ['54 pays • 1 continent', '54 countries • 1 continent', 'Nchi 54 • Bara 1', '54 دولة • قارة واحدة'],
  'st_countries': ['Pays', 'Countries', 'Nchi', 'دول'],
  'st_regions': ['Régions', 'Regions', 'Kanda', 'مناطق'],
  'st_people': ['Habitants', 'Inhabitants', 'Wakazi', 'السكان'],
  'st_area': ['Superficie', 'Area', 'Eneo', 'المساحة'],
  'moments_home': ['Ce qui marque le temps', 'What marks the times', 'Yanayoashiria wakati', 'ما يميّز هذا الزمن'],
  'wonders_home': ["Merveilles d'Afrique", 'Wonders of Africa', 'Maajabu ya Afrika', 'عجائب أفريقيا'],
  'langs_home': ["Langues d'Afrique", 'Languages of Africa', 'Lugha za Afrika', 'لغات أفريقيا'],
};
