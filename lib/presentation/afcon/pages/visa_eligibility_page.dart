// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/visa_eligibility_page.dart
// 🛂 PAGE VISA CAN 2027 — 195 pays · design clair pro · Supabase Edge
// ─ Formulaire + résultats + guides officiels
// ─ Historique asynchrone (Supabase)
// ─ Assistant IA (Tavily + Mistral via Edge Function)
// ─ 5 langues (EN · FR · SW · PT · AR) + RTL arabe
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/afcon_light_theme.dart';
import '../models/visa_models.dart';
import '../services/visa_eligibility_service.dart';
import 'visa_admin_page.dart';

const _kGreen = Color(0xFF006B3F);
const _kGreenDeep = Color(0xFF0B4D33);
const _kLime = Color(0xFF1FCF4A);
const _kRed = Color(0xFFE5322D);
const _kYellow = Color(0xFFFFD500);
const _kOrange = Color(0xFFFF8F1F);
const _kCyan = Color(0xFF19B9E8);
const _kText = Color(0xFF0B3B2B);
const _kMuted = Color(0xFF4A6A5C);
const _kFaint = Color(0xFF8AA196);
const _kLine = Color(0x1F006B3F);

// ═══════════════════════════════════════════════════════════════════════════
// 🌍 TRADUCTIONS VISA (EN · FR · SW · PT · AR)
// ═══════════════════════════════════════════════════════════════════════════

class _V {
  final String code;
  const _V._(this.code);
  static const _supported = {'en', 'fr', 'sw', 'pt', 'ar'};
  factory _V.of(BuildContext c) {
    final loc = Localizations.localeOf(c);
    return _V._(_supported.contains(loc.languageCode) ? loc.languageCode : 'en');
  }
  bool get isRtl => code == 'ar';
  String t(String key) => _visaStrings[code]?[key] ?? _visaStrings['en']![key]!;
}

const Map<String, Map<String, String>> _visaStrings = {
  'en': {
    'title': 'Visa Eligibility CAN 2027',
    'history': 'History',
    'admin': 'Admin',
    'assistant': 'Assistant',
    'banner': '⚠️ 100% free assistance, no payment accepted',
    'tab_form': 'Form',
    'tab_results': 'Results',
    'tab_guides': 'Guides',
    'info_personal': 'Personal information',
    'info_travel': 'Travel details',
    'nationality': 'Nationality',
    'residence': 'Country of residence',
    'purpose': 'Purpose of travel',
    'stay_days': 'Length of stay',
    'passport': 'Passport valid 6+ months',
    'passport_sub': 'Required for travel',
    'check': 'Check my eligibility',
    'checking': 'Checking…',
    'select_country': 'Select…',
    'search_country': 'Search country (name, ISO2, ISO3)…',
    'countries_count': '{n} countries',
    'results_count': '{n} result{s}',
    'summary': 'Summary',
    'verified_at': 'Checked on',
    'eatv': '💡 East Africa Tourist Visa (EATV) available\n1 single visa → KE + TZ + UG + RW + BI · ~100 USD · 90 days',
    'eligible': 'ELIGIBLE',
    'not_eligible': 'NOT ELIGIBLE',
    'delay': 'Processing',
    'cost': 'Cost',
    'stay_max': 'Max stay',
    'docs_required': '📄 Required documents',
    'steps': '🚀 Steps to follow',
    'warnings': '⚠️ Warnings',
    'official_site': 'Official site',
    'empty_results': 'Fill out the form to check your eligibility',
    'error_nationality': 'Select your nationality and residence',
    'guides_title': 'Official CAN 2027 guides',
    'capital': 'Capital',
    'official': 'Official',
    'common_visa': 'Common visa',
    'eatv_title': 'East Africa Tourist Visa (EATV)',
    'eatv_desc': 'A single visa for 5 countries: Kenya, Tanzania, Uganda, Rwanda, Burundi. Ideal for supporters following multiple matches.',
    'tag_100': '100 USD',
    'tag_90': '90 days',
    'tag_5': '5 countries',
    'tag_multi': 'Multi-entry',
    'eatv_site': 'EAC official site',
    'reminders': 'Important reminders',
    'rem_vaccine_t': 'Yellow fever vaccination',
    'rem_vaccine_s': 'International certificate required',
    'rem_malaria_t': 'Malaria prophylaxis',
    'rem_malaria_s': 'Recommended for all 3 host countries',
    'rem_insurance_t': 'Travel insurance',
    'rem_insurance_s': 'Strongly recommended (repatriation included)',
    'rem_ticket_t': 'Match ticket',
    'rem_ticket_s': 'Print your CAN 2027 ticket confirmation',
    'history_title': 'Check history',
    'history_empty': 'No checks in history.',
    'history_clear': 'Clear',
    'assistant_title': 'Visa Assistant',
    'assistant_sub': 'Ask your question · Answer in 24h',
    'assistant_email': 'Email',
    'assistant_phone': 'Phone (WhatsApp preferred)',
    'assistant_message': 'Your question',
    'assistant_message_hint': 'Describe your situation in detail…',
    'assistant_send': 'Send message',
    'assistant_sending': 'Sending…',
    'assistant_success': '✅ Message sent! An assistant will reply within 24h.',
    'assistant_error': 'Error',
    'assistant_disclaimer': 'This service is informational. Final decisions belong to consular authorities.',
    'faq_1_q': 'Which visa to attend CAN 2027 matches?',
    'faq_1_a': 'Standard tourist visa for most nationalities. Some countries have visa exemption or visa on arrival. Check your eligibility with the form.',
    'faq_2_q': 'What is the East Africa Tourist Visa?',
    'faq_2_a': 'A single visa (~100 USD) valid 90 days for Kenya, Tanzania, Uganda, Rwanda and Burundi. Ideal for multi-country supporters.',
    'faq_3_q': 'Do I need a yellow fever certificate?',
    'faq_3_a': 'Yes, the international yellow fever vaccination certificate is mandatory to enter all 3 host countries.',
    'faq_4_q': 'When should I apply for the visa?',
    'faq_4_a': 'At least 2 to 4 weeks before departure. Some e-visas are issued within 3 to 5 working days.',
    'faq_5_q': 'Is the service paid?',
    'faq_5_a': 'No, this service is 100% free. No payment will ever be requested. Official visa fees are paid directly on government sites.',
    'faq_6_q': 'What to do if my visa is refused?',
    'faq_6_a': 'Contact the embassy or consulate of the country. Check the reasons for refusal and appeal options. Never pay an unofficial intermediary.',
  },
  'fr': {
    'title': 'Éligibilité Visa CAN 2027',
    'history': 'Historique',
    'admin': 'Admin',
    'assistant': 'Assistant',
    'banner': '⚠️ Assistance 100% gratuite, aucun paiement accepté',
    'tab_form': 'Formulaire',
    'tab_results': 'Résultats',
    'tab_guides': 'Guides',
    'info_personal': 'Informations personnelles',
    'info_travel': 'Détails du voyage',
    'nationality': 'Nationalité',
    'residence': 'Pays de résidence',
    'purpose': 'Motif du voyage',
    'stay_days': 'Durée du séjour',
    'passport': 'Passeport valide 6+ mois',
    'passport_sub': 'Obligatoire pour voyager',
    'check': 'Vérifier mon éligibilité',
    'checking': 'Vérification…',
    'select_country': 'Sélectionner…',
    'search_country': 'Rechercher un pays (nom, ISO2, ISO3)…',
    'countries_count': '{n} pays',
    'results_count': '{n} résultat{s}',
    'summary': 'Résumé',
    'verified_at': 'Vérifié le',
    'eatv': '💡 East Africa Tourist Visa (EATV) disponible\n1 visa unique → KE + TZ + UG + RW + BI · ~100 USD · 90 jours',
    'eligible': 'ÉLIGIBLE',
    'not_eligible': 'NON ÉLIGIBLE',
    'delay': 'Délai',
    'cost': 'Coût',
    'stay_max': 'Séjour max',
    'docs_required': '📄 Documents requis',
    'steps': '🚀 Étapes à suivre',
    'warnings': '⚠️ Avertissements',
    'official_site': 'Site officiel',
    'empty_results': 'Remplissez le formulaire pour vérifier votre éligibilité',
    'error_nationality': 'Sélectionnez votre nationalité et résidence',
    'guides_title': 'Guides officiels CAN 2027',
    'capital': 'Capitale',
    'official': 'Officiel',
    'common_visa': 'Visa commun',
    'eatv_title': 'East Africa Tourist Visa (EATV)',
    'eatv_desc': 'Un visa unique pour 5 pays : Kenya, Tanzanie, Ouganda, Rwanda, Burundi. Idéal pour les supporters multi-pays.',
    'tag_100': '100 USD',
    'tag_90': '90 jours',
    'tag_5': '5 pays',
    'tag_multi': 'Multi-entrées',
    'eatv_site': 'Site officiel EAC',
    'reminders': 'Rappels importants',
    'rem_vaccine_t': 'Vaccination fièvre jaune',
    'rem_vaccine_s': 'Certificat international obligatoire',
    'rem_malaria_t': 'Prophylaxie paludisme',
    'rem_malaria_s': 'Recommandée pour les 3 pays hôtes',
    'rem_insurance_t': 'Assurance voyage',
    'rem_insurance_s': 'Fortement recommandée (rapatriement inclus)',
    'rem_ticket_t': 'Billet de match',
    'rem_ticket_s': 'Imprimez votre confirmation CAN 2027',
    'history_title': 'Historique des vérifications',
    'history_empty': 'Aucune vérification dans l\'historique.',
    'history_clear': 'Effacer',
    'assistant_title': 'Assistant Visa',
    'assistant_sub': 'Posez votre question · Réponse sous 24h',
    'assistant_email': 'Email',
    'assistant_phone': 'Téléphone (WhatsApp de préférence)',
    'assistant_message': 'Votre question',
    'assistant_message_hint': 'Décrivez votre situation en détail…',
    'assistant_send': 'Envoyer le message',
    'assistant_sending': 'Envoi…',
    'assistant_success': '✅ Message envoyé ! Un assistant vous répondra sous 24h.',
    'assistant_error': 'Erreur',
    'assistant_disclaimer': 'Ce service est informatif. Les décisions finales appartiennent aux autorités consulaires.',
    'faq_1_q': 'Quel visa pour assister aux matchs CAN 2027 ?',
    'faq_1_a': 'Visa touristique standard pour la plupart des nationalités. Certains pays bénéficient d\'exemption ou visa à l\'arrivée. Vérifiez votre éligibilité avec le formulaire.',
    'faq_2_q': 'Qu\'est-ce que le East Africa Tourist Visa ?',
    'faq_2_a': 'Un visa unique (~100 USD) valable 90 jours pour Kenya, Tanzanie, Ouganda, Rwanda, Burundi. Idéal pour supporters multi-pays.',
    'faq_3_q': 'Faut-il un certificat de fièvre jaune ?',
    'faq_3_a': 'Oui, le certificat international de vaccination contre la fièvre jaune est obligatoire pour entrer dans les 3 pays hôtes.',
    'faq_4_q': 'Quand demander le visa ?',
    'faq_4_a': 'Au moins 2 à 4 semaines avant le départ. Certains e-visas sont délivrés en 3 à 5 jours ouvrés.',
    'faq_5_q': 'Le service est-il payant ?',
    'faq_5_a': 'Non, 100 % gratuit. Aucun paiement demandé. Les frais de visa officiels sont payés sur les sites gouvernementaux.',
    'faq_6_q': 'Que faire si mon visa est refusé ?',
    'faq_6_a': 'Contactez l\'ambassade ou le consulat. Vérifiez les motifs de refus et possibilités de recours. Ne payez jamais un intermédiaire non officiel.',
  },
  'sw': {
    'title': 'Ustahiki wa Visa CAN 2027',
    'history': 'Historia',
    'admin': 'Msimamizi',
    'assistant': 'Msaidizi',
    'banner': '⚠️ Usaidizi wa bure 100%, hakuna malipo yanayokubaliwa',
    'tab_form': 'Fomu',
    'tab_results': 'Matokeo',
    'tab_guides': 'Mwongozo',
    'info_personal': 'Taarifa binafsi',
    'info_travel': 'Maelezo ya safari',
    'nationality': 'Uraia',
    'residence': 'Nchi ya makazi',
    'purpose': 'Madhumuni ya safari',
    'stay_days': 'Muda wa kukaa',
    'passport': 'Pasipoti halali miezi 6+',
    'passport_sub': 'Inahitajika kwa kusafiri',
    'check': 'Angalia ustahiki wangu',
    'checking': 'Inakagua…',
    'select_country': 'Chagua…',
    'search_country': 'Tafuta nchi (jina, ISO2, ISO3)…',
    'countries_count': 'Nchi {n}',
    'results_count': 'Matokeo {n}',
    'summary': 'Muhtasari',
    'verified_at': 'Imekaguliwa',
    'eatv': '💡 East Africa Tourist Visa (EATV) inapatikana\nVisa 1 → KE + TZ + UG + RW + BI · ~100 USD · siku 90',
    'eligible': 'INASTAHIKI',
    'not_eligible': 'HAISTAHIKI',
    'delay': 'Muda',
    'cost': 'Gharama',
    'stay_max': 'Upeo',
    'docs_required': '📄 Hati zinazohitajika',
    'steps': '🚀 Hatua za kufuata',
    'warnings': '⚠️ Maonyo',
    'official_site': 'Tovuti rasmi',
    'empty_results': 'Jaza fomu ili kuangalia ustahiki wako',
    'error_nationality': 'Chagua uraia na makazi yako',
    'guides_title': 'Mwongozo rasmi wa CAN 2027',
    'capital': 'Mji mkuu',
    'official': 'Rasmi',
    'common_visa': 'Visa ya kawaida',
    'eatv_title': 'East Africa Tourist Visa (EATV)',
    'eatv_desc': 'Visa moja kwa nchi 5: Kenya, Tanzania, Uganda, Rwanda, Burundi.',
    'tag_100': '100 USD',
    'tag_90': 'siku 90',
    'tag_5': 'nchi 5',
    'tag_multi': 'Maingizo mengi',
    'eatv_site': 'Tovuti rasmi ya EAC',
    'reminders': 'Vikumbusho muhimu',
    'rem_vaccine_t': 'Chanjo ya homa ya manjano',
    'rem_vaccine_s': 'Cheti cha kimataifa kinahitajika',
    'rem_malaria_t': 'Dawa za malaria',
    'rem_malaria_s': 'Inapendekezwa kwa nchi zote 3',
    'rem_insurance_t': 'Bima ya safari',
    'rem_insurance_s': 'Inapendekezwa sana',
    'rem_ticket_t': 'Tikiti ya mechi',
    'rem_ticket_s': 'Chapisha uthibitisho wako wa CAN 2027',
    'history_title': 'Historia ya ukaguzi',
    'history_empty': 'Hakuna ukaguzi katika historia.',
    'history_clear': 'Futa',
    'assistant_title': 'Msaidizi wa Visa',
    'assistant_sub': 'Uliza swali lako · Jibu ndani ya saa 24',
    'assistant_email': 'Barua pepe',
    'assistant_phone': 'Simu (WhatsApp inapendekezwa)',
    'assistant_message': 'Swali lako',
    'assistant_message_hint': 'Eleza hali yako kwa undani…',
    'assistant_send': 'Tuma ujumbe',
    'assistant_sending': 'Inatuma…',
    'assistant_success': '✅ Ujumbe umetumwa! Msaidizi atajibu ndani ya saa 24.',
    'assistant_error': 'Hitilafu',
    'assistant_disclaimer': 'Huduma hii ni ya kutoa taarifa tu.',
    'faq_1_q': 'Visa gani kwa mechi za CAN 2027?',
    'faq_1_a': 'Visa ya kawaida ya utalii kwa uraia mwingi.',
    'faq_2_q': 'East Africa Tourist Visa ni nini?',
    'faq_2_a': 'Visa moja (~100 USD) halali siku 90 kwa nchi 5.',
    'faq_3_q': 'Je, ninahitaji cheti cha homa ya manjano?',
    'faq_3_a': 'Ndiyo, cheti cha kimataifa ni lazima.',
    'faq_4_q': 'Niombe lini visa?',
    'faq_4_a': 'Angalau wiki 2-4 kabla ya safari.',
    'faq_5_q': 'Je, huduma ni ya kulipwa?',
    'faq_5_a': 'Hapana, bure 100%.',
    'faq_6_q': 'Nifanye nini ikiwa visa imekataliwa?',
    'faq_6_a': 'Wasiliana na ubalozi au konseli.',
  },
  'pt': {
    'title': 'Elegibilidade Visto CAN 2027',
    'history': 'Histórico',
    'admin': 'Admin',
    'assistant': 'Assistente',
    'banner': '⚠️ Assistência 100% gratuita, sem pagamentos aceites',
    'tab_form': 'Formulário',
    'tab_results': 'Resultados',
    'tab_guides': 'Guias',
    'info_personal': 'Informações pessoais',
    'info_travel': 'Detalhes da viagem',
    'nationality': 'Nacionalidade',
    'residence': 'País de residência',
    'purpose': 'Motivo da viagem',
    'stay_days': 'Duração da estadia',
    'passport': 'Passaporte válido 6+ meses',
    'passport_sub': 'Obrigatório para viajar',
    'check': 'Verificar elegibilidade',
    'checking': 'A verificar…',
    'select_country': 'Selecionar…',
    'search_country': 'Pesquisar país (nome, ISO2, ISO3)…',
    'countries_count': '{n} países',
    'results_count': '{n} resultado{s}',
    'summary': 'Resumo',
    'verified_at': 'Verificado em',
    'eatv': '💡 East Africa Tourist Visa (EATV) disponível\n1 visto → KE + TZ + UG + RW + BI · ~100 USD · 90 dias',
    'eligible': 'ELEGÍVEL',
    'not_eligible': 'NÃO ELEGÍVEL',
    'delay': 'Prazo',
    'cost': 'Custo',
    'stay_max': 'Estadia máx',
    'docs_required': '📄 Documentos necessários',
    'steps': '🚀 Passos a seguir',
    'warnings': '⚠️ Avisos',
    'official_site': 'Site oficial',
    'empty_results': 'Preencha o formulário para verificar a sua elegibilidade',
    'error_nationality': 'Selecione nacionalidade e residência',
    'guides_title': 'Guias oficiais CAN 2027',
    'capital': 'Capital',
    'official': 'Oficial',
    'common_visa': 'Visto comum',
    'eatv_title': 'East Africa Tourist Visa (EATV)',
    'eatv_desc': 'Um visto único para 5 países: Quénia, Tanzânia, Uganda, Ruanda, Burundi.',
    'tag_100': '100 USD',
    'tag_90': '90 dias',
    'tag_5': '5 países',
    'tag_multi': 'Múltiplas entradas',
    'eatv_site': 'Site oficial EAC',
    'reminders': 'Lembretes importantes',
    'rem_vaccine_t': 'Vacinação febre amarela',
    'rem_vaccine_s': 'Certificado internacional obrigatório',
    'rem_malaria_t': 'Profilaxia malária',
    'rem_malaria_s': 'Recomendada para os 3 países',
    'rem_insurance_t': 'Seguro de viagem',
    'rem_insurance_s': 'Altamente recomendado',
    'rem_ticket_t': 'Bilhete de jogo',
    'rem_ticket_s': 'Imprima a sua confirmação CAN 2027',
    'history_title': 'Histórico de verificações',
    'history_empty': 'Sem verificações no histórico.',
    'history_clear': 'Limpar',
    'assistant_title': 'Assistente Visto',
    'assistant_sub': 'Faça a sua pergunta · Resposta em 24h',
    'assistant_email': 'Email',
    'assistant_phone': 'Telefone (WhatsApp preferível)',
    'assistant_message': 'A sua pergunta',
    'assistant_message_hint': 'Descreva a sua situação em detalhe…',
    'assistant_send': 'Enviar mensagem',
    'assistant_sending': 'A enviar…',
    'assistant_success': '✅ Mensagem enviada! Um assistente responderá em 24h.',
    'assistant_error': 'Erro',
    'assistant_disclaimer': 'Este serviço é informativo.',
    'faq_1_q': 'Que visto para os jogos CAN 2027?',
    'faq_1_a': 'Visto turístico padrão para a maioria das nacionalidades.',
    'faq_2_q': 'O que é o East Africa Tourist Visa?',
    'faq_2_a': 'Um visto único (~100 USD) válido 90 dias para 5 países.',
    'faq_3_q': 'Preciso de certificado de febre amarela?',
    'faq_3_a': 'Sim, o certificado internacional é obrigatório.',
    'faq_4_q': 'Quando pedir o visto?',
    'faq_4_a': 'Pelo menos 2 a 4 semanas antes da partida.',
    'faq_5_q': 'O serviço é pago?',
    'faq_5_a': 'Não, 100% gratuito.',
    'faq_6_q': 'E se o visto for recusado?',
    'faq_6_a': 'Contacte a embaixada ou consulado.',
  },
  'ar': {
    'title': 'أهلية تأشيرة كأس إفريقيا 2027',
    'history': 'السجل',
    'admin': 'المسؤول',
    'assistant': 'المساعد',
    'banner': '⚠️ مساعدة مجانية 100%، لا تُقبل المدفوعات',
    'tab_form': 'النموذج',
    'tab_results': 'النتائج',
    'tab_guides': 'الأدلة',
    'info_personal': 'المعلومات الشخصية',
    'info_travel': 'تفاصيل السفر',
    'nationality': 'الجنسية',
    'residence': 'بلد الإقامة',
    'purpose': 'سبب السفر',
    'stay_days': 'مدة الإقامة',
    'passport': 'جواز سفر صالح 6+ أشهر',
    'passport_sub': 'مطلوب للسفر',
    'check': 'التحقق من أهليتي',
    'checking': 'جاري التحقق…',
    'select_country': 'اختر…',
    'search_country': 'ابحث عن دولة (الاسم، ISO2، ISO3)…',
    'countries_count': '{n} دولة',
    'results_count': '{n} نتيجة',
    'summary': 'الملخص',
    'verified_at': 'تم التحقق في',
    'eatv': '💡 تأشيرة شرق أفريقيا السياحية متاحة\nتأشيرة واحدة → KE + TZ + UG + RW + BI · ~100 دولار · 90 يوم',
    'eligible': 'مؤهل',
    'not_eligible': 'غير مؤهل',
    'delay': 'المدة',
    'cost': 'التكلفة',
    'stay_max': 'الحد الأقصى',
    'docs_required': '📄 المستندات المطلوبة',
    'steps': '🚀 الخطوات',
    'warnings': '⚠️ تحذيرات',
    'official_site': 'الموقع الرسمي',
    'empty_results': 'املأ النموذج للتحقق من أهليتك',
    'error_nationality': 'اختر جنسيتك وإقامتك',
    'guides_title': 'الأدلة الرسمية لكأس إفريقيا 2027',
    'capital': 'العاصمة',
    'official': 'رسمي',
    'common_visa': 'تأشيرة مشتركة',
    'eatv_title': 'تأشيرة شرق أفريقيا السياحية',
    'eatv_desc': 'تأشيرة واحدة لـ 5 دول: كينيا، تنزانيا، أوغندا، رواندا، بوروندي.',
    'tag_100': '100 دولار',
    'tag_90': '90 يوم',
    'tag_5': '5 دول',
    'tag_multi': 'دخول متعدد',
    'eatv_site': 'الموقع الرسمي لـ EAC',
    'reminders': 'تذكيرات هامة',
    'rem_vaccine_t': 'لقاح الحمى الصفراء',
    'rem_vaccine_s': 'الشهادة الدولية مطلوبة',
    'rem_malaria_t': 'الوقاية من الملاريا',
    'rem_malaria_s': 'موصى بها للدول الثلاث',
    'rem_insurance_t': 'تأمين السفر',
    'rem_insurance_s': 'موصى به بشدة',
    'rem_ticket_t': 'تذكرة المباراة',
    'rem_ticket_s': 'اطبع تأكيد CAN 2027',
    'history_title': 'سجل التحقق',
    'history_empty': 'لا توجد عمليات تحقق في السجل.',
    'history_clear': 'مسح',
    'assistant_title': 'مساعد التأشيرة',
    'assistant_sub': 'اطرح سؤالك · الرد خلال 24 ساعة',
    'assistant_email': 'البريد الإلكتروني',
    'assistant_phone': 'الهاتف (يفضل واتساب)',
    'assistant_message': 'سؤالك',
    'assistant_message_hint': 'صف حالتك بالتفصيل…',
    'assistant_send': 'إرسال الرسالة',
    'assistant_sending': 'جاري الإرسال…',
    'assistant_success': '✅ تم الإرسال! سيرد المساعد خلال 24 ساعة.',
    'assistant_error': 'خطأ',
    'assistant_disclaimer': 'هذه الخدمة إعلامية فقط.',
    'faq_1_q': 'أي تأشيرة لحضور مباريات CAN 2027؟',
    'faq_1_a': 'تأشيرة سياحية قياسية لمعظم الجنسيات.',
    'faq_2_q': 'ما هي تأشيرة شرق أفريقيا السياحية؟',
    'faq_2_a': 'تأشيرة واحدة (~100 دولار) صالحة 90 يوم لـ 5 دول.',
    'faq_3_q': 'هل أحتاج شهادة الحمى الصفراء؟',
    'faq_3_a': 'نعم، الشهادة الدولية إلزامية.',
    'faq_4_q': 'متى أطلب التأشيرة؟',
    'faq_4_a': 'على الأقل 2-4 أسابيع قبل المغادرة.',
    'faq_5_q': 'هل الخدمة مدفوعة؟',
    'faq_5_a': 'لا، مجانية 100%.',
    'faq_6_q': 'ماذا لو رُفضت تأشيرتي؟',
    'faq_6_a': 'تواصل مع السفارة أو القنصلية.',
  },
};

// ═══════════════════════════════════════════════════════════════════════════
// 🧭 PROVIDERS
// ═══════════════════════════════════════════════════════════════════════════

final userRoleProvider = StateProvider<String>((ref) => 'user');

final visaServiceProvider = Provider<VisaEligibilityService>((ref) {
  final svc = VisaEligibilityService(supabase: Supabase.instance.client);
  ref.onDispose(svc.dispose);
  return svc;
});

// ═══════════════════════════════════════════════════════════════════════════
// 📄 PAGE
// ═══════════════════════════════════════════════════════════════════════════

class VisaEligibilityPage extends ConsumerStatefulWidget {
  const VisaEligibilityPage({super.key});

  @override
  ConsumerState<VisaEligibilityPage> createState() => _VisaEligibilityPageState();
}

class _VisaEligibilityPageState extends ConsumerState<VisaEligibilityPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late final TabController _tabCtrl = TabController(length: 3, vsync: this);

  CountryInfo? _nationality = CountryInfo.byIso2('FR');
  CountryInfo? _residence = CountryInfo.byIso2('FR');
  String _purpose = 'Match attendance';
  int _stayDays = 21;
  bool _hasPassport = true;
  bool _loading = false;
  String? _error;
  VisaEligibilityResponse? _result;

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final v = _V.of(context);
    if (!_formKey.currentState!.validate()) return;
    if (_nationality == null || _residence == null) {
      setState(() => _error = v.t('error_nationality'));
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });
    HapticFeedback.mediumImpact();
    try {
      final svc = ref.read(visaServiceProvider);
      final res = await svc.check(
        nationality: _nationality!.iso2,
        residence: _residence!.iso2,
        purpose: _purpose,
        stayDays: _stayDays,
        hasPassport: _hasPassport,
      );
      if (!mounted) return;
      setState(() => _result = res);
      await Future.delayed(const Duration(milliseconds: 150));
      if (_result != null && mounted) _tabCtrl.animateTo(1);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openHistory() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _HistorySheet(svc: ref.read(visaServiceProvider)),
      );

  void _openAssistant() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _AssistantSheet(
          svc: ref.read(visaServiceProvider),
          nationality: _nationality,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final v = _V.of(context);
    final isAdmin = ref.watch(userRoleProvider) == 'admin';
    return Directionality(
      textDirection: v.isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          iconTheme: const IconThemeData(color: _kText),
          title: Text(v.t('title'),
              style: const TextStyle(
                  color: _kText,
                  fontWeight: FontWeight.bold,
                  fontSize: 16)),
          actions: [
            IconButton(
              icon: const Icon(Icons.history, color: _kGreen),
              tooltip: v.t('history'),
              onPressed: _openHistory,
            ),
            if (isAdmin)
              IconButton(
                icon: const Icon(Icons.admin_panel_settings, color: _kRed),
                tooltip: v.t('admin'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const VisaAdminPage()),
                ),
              ),
            const SizedBox(width: 4),
          ],
        ),
        body: Column(
          children: [
            _MultilingualBanner(),
            Expanded(
              child: Column(
                children: [
                  Container(
                    color: Colors.white,
                    child: TabBar(
                      controller: _tabCtrl,
                      labelColor: _kGreen,
                      unselectedLabelColor: _kFaint,
                      indicatorColor: _kGreen,
                      indicatorWeight: 3,
                      labelStyle: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13),
                      tabs: [
                        Tab(text: v.t('tab_form'), icon: const Icon(Icons.edit_note)),
                        Tab(text: v.t('tab_results'), icon: const Icon(Icons.check_circle)),
                        Tab(text: v.t('tab_guides'), icon: const Icon(Icons.book)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      controller: _tabCtrl,
                      children: [
                        _FormTab(
                          formKey: _formKey,
                          nationality: _nationality,
                          residence: _residence,
                          purpose: _purpose,
                          stayDays: _stayDays,
                          hasPassport: _hasPassport,
                          loading: _loading,
                          error: _error,
                          onNationality: (c) => setState(() => _nationality = c),
                          onResidence: (c) => setState(() => _residence = c),
                          onPurpose: (val) => setState(() => _purpose = val),
                          onStayDays: (val) => setState(() => _stayDays = val),
                          onHasPassport: (val) =>
                              setState(() => _hasPassport = val),
                          onSubmit: _submit,
                        ),
                        _ResultsTab(result: _result, error: _error),
                        const _GuidesTab(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openAssistant,
          backgroundColor: _kGreen,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.support_agent),
          label: Text(v.t('assistant'),
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🚨 BANDEAU MULTILINGUE (scroll horizontal 5 langues)
// ═══════════════════════════════════════════════════════════════════════════

class _MultilingualBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: _kRed,
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: const SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            Text("⚠️ Assistance 100% gratuite, aucun paiement accepté  |  ",
                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
            Text("⚠️ Free assistance, no payment accepted  |  ",
                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
            Text("⚠️ Usaidizi wa bure, hakuna malipo  |  ",
                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
            Text("⚠️ Assistência gratuita, sem pagamentos  |  ",
                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
            Text("⚠️ مساعدة مجانية، لا تُقبل المدفوعات",
                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📝 ONGLET FORMULAIRE
// ═══════════════════════════════════════════════════════════════════════════

class _FormTab extends StatefulWidget {
  const _FormTab({
    required this.formKey,
    required this.nationality,
    required this.residence,
    required this.purpose,
    required this.stayDays,
    required this.hasPassport,
    required this.loading,
    required this.error,
    required this.onNationality,
    required this.onResidence,
    required this.onPurpose,
    required this.onStayDays,
    required this.onHasPassport,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final CountryInfo? nationality;
  final CountryInfo? residence;
  final String purpose;
  final int stayDays;
  final bool hasPassport;
  final bool loading;
  final String? error;
  final ValueChanged<CountryInfo?> onNationality;
  final ValueChanged<CountryInfo?> onResidence;
  final ValueChanged<String> onPurpose;
  final ValueChanged<int> onStayDays;
  final ValueChanged<bool> onHasPassport;
  final VoidCallback onSubmit;

  @override
  State<_FormTab> createState() => _FormTabState();
}

class _FormTabState extends State<_FormTab> {
  @override
  Widget build(BuildContext context) {
    final v = _V.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: widget.formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SectionHeader(title: v.t('info_personal'), icon: Icons.person),
            const SizedBox(height: 12),
            _CountryField(
              label: v.t('nationality'),
              value: widget.nationality,
              onChanged: widget.onNationality,
            ),
            const SizedBox(height: 12),
            _CountryField(
              label: v.t('residence'),
              value: widget.residence,
              onChanged: widget.onResidence,
            ),
            const SizedBox(height: 20),
            _SectionHeader(title: v.t('info_travel'), icon: Icons.flight),
            const SizedBox(height: 12),
            _dropdown(
              v.t('purpose'),
              widget.purpose,
              const [
                'Match attendance',
                'Tourism',
                'Business',
                'Family visit',
                'Transit',
              ],
              (val) => widget.onPurpose(val ?? 'Tourism'),
            ),
            const SizedBox(height: 12),
            _StaySlider(
              value: widget.stayDays,
              onChanged: widget.onStayDays,
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(v.t('passport'),
                  style: const TextStyle(
                      color: _kText,
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
              subtitle: Text(v.t('passport_sub'),
                  style: const TextStyle(color: _kFaint, fontSize: 11)),
              value: widget.hasPassport,
              activeColor: _kGreen,
              onChanged: widget.onHasPassport,
            ),
            if (widget.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _kRed.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _kRed.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: _kRed, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(widget.error!,
                            style: const TextStyle(color: _kRed, fontSize: 12)),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: widget.loading ? null : widget.onSubmit,
                icon: widget.loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.search),
                label: Text(widget.loading ? v.t('checking') : v.t('check')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  textStyle: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _dropdown(String label, String value, List<String> items,
      ValueChanged<String?> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: _kMuted,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.3)),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          value: value,
          isExpanded: true,
          decoration: InputDecoration(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            filled: true,
            fillColor: Colors.grey.shade50,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.grey.shade300)),
          ),
          items: items
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.icon});
  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: _kGreen.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: _kGreen, size: 16),
        ),
        const SizedBox(width: 8),
        Text(title,
            style: const TextStyle(
                color: _kText,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.2)),
      ],
    );
  }
}

class _CountryField extends StatefulWidget {
  const _CountryField({
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final CountryInfo? value;
  final ValueChanged<CountryInfo?> onChanged;

  @override
  State<_CountryField> createState() => _CountryFieldState();
}

class _CountryFieldState extends State<_CountryField> {
  @override
  Widget build(BuildContext context) {
    final v = _V.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label,
            style: const TextStyle(
                color: _kMuted,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.3)),
        const SizedBox(height: 4),
        InkWell(
          onTap: () async {
            final picked = await showModalBottomSheet<CountryInfo>(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => CountryPickerSheet(current: widget.value),
            );
            if (picked != null) widget.onChanged(picked);
          },
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              children: [
                Text(widget.value?.flag ?? '🌍',
                    style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.value?.nameFr ?? v.t('select_country'),
                    style: TextStyle(
                      color: widget.value == null ? _kFaint : _kText,
                      fontSize: 14,
                      fontWeight: widget.value == null
                          ? FontWeight.normal
                          : FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(Icons.arrow_drop_down, color: _kFaint),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class CountryPickerSheet extends StatefulWidget {
  const CountryPickerSheet({super.key, this.current});
  final CountryInfo? current;

  @override
  State<CountryPickerSheet> createState() => _CountryPickerSheetState();
}

class _CountryPickerSheetState extends State<CountryPickerSheet> {
  final _ctrl = TextEditingController();
  List<CountryInfo> _results = CountryInfo.all;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(() {
      setState(() => _results = CountryInfo.search(_ctrl.text));
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = _V.of(context);
    final total = CountryInfo.all.length;
    final count = _results.length;
    final sLabel = count > 1 ? 's' : '';
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _ctrl,
              autofocus: true,
              decoration: InputDecoration(
                hintText: v.t('search_country'),
                prefixIcon: const Icon(Icons.search, color: _kGreen),
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(v.t('countries_count').replaceAll('{n}', '$total'),
                    style: const TextStyle(color: _kFaint, fontSize: 11)),
                const Spacer(),
                Text(v.t('results_count')
                        .replaceAll('{n}', '$count')
                        .replaceAll('{s}', sLabel),
                    style: const TextStyle(
                        color: _kGreen,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _results.length,
              itemBuilder: (context, i) {
                final c = _results[i];
                final selected = c.iso2 == widget.current?.iso2;
                return ListTile(
                  leading: Text(c.flag, style: const TextStyle(fontSize: 22)),
                  title: Text(c.nameFr,
                      style: TextStyle(
                        fontWeight:
                            selected ? FontWeight.bold : FontWeight.w500,
                        color: selected ? _kGreen : _kText,
                      )),
                  subtitle: Text('${c.iso2} · ${c.iso3} · ${c.region}',
                      style: const TextStyle(color: _kFaint, fontSize: 11)),
                  trailing: selected
                      ? const Icon(Icons.check_circle,
                          color: _kGreen, size: 18)
                      : null,
                  onTap: () => Navigator.pop(context, c),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StaySlider extends StatelessWidget {
  const _StaySlider({required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final v = _V.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(v.t('stay_days'),
                style: const TextStyle(
                    color: _kMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.3)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _kGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('$value ${value > 1 ? 'jours' : 'jour'}',
                  style: const TextStyle(
                      color: _kGreen,
                      fontSize: 13,
                      fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Slider(
          value: value.toDouble(),
          min: 1,
          max: 90,
          divisions: 89,
          activeColor: _kGreen,
          inactiveColor: _kGreen.withOpacity(0.2),
          onChanged: (val) => onChanged(val.round()),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: () => onChanged(7),
              child: const Text('7 j', style: TextStyle(fontSize: 11)),
            ),
            TextButton(
              onPressed: () => onChanged(14),
              child: const Text('14 j', style: TextStyle(fontSize: 11)),
            ),
            TextButton(
              onPressed: () => onChanged(21),
              child: const Text('21 j', style: TextStyle(fontSize: 11)),
            ),
            TextButton(
              onPressed: () => onChanged(30),
              child: const Text('30 j', style: TextStyle(fontSize: 11)),
            ),
            TextButton(
              onPressed: () => onChanged(90),
              child: const Text('90 j', style: TextStyle(fontSize: 11)),
            ),
          ],
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📊 ONGLET RÉSULTATS
// ═══════════════════════════════════════════════════════════════════════════

class _ResultsTab extends StatelessWidget {
  const _ResultsTab({this.result, this.error});
  final VisaEligibilityResponse? result;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final v = _V.of(context);
    if (error != null && result == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 64, color: _kRed),
              const SizedBox(height: 12),
              Text(error!,
                  style: const TextStyle(color: _kRed, fontSize: 14),
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }
    if (result == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.travel_explore, size: 64, color: _kFaint),
              const SizedBox(height: 12),
              Text(v.t('empty_results'),
                  style: const TextStyle(color: _kFaint, fontSize: 14),
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                _kGreen.withOpacity(0.08),
                _kLime.withOpacity(0.08),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _kGreen.withOpacity(0.2)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.summarize, color: _kGreen, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(v.t('summary'),
                        style: const TextStyle(
                            color: _kGreen,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.3)),
                    const SizedBox(height: 4),
                    Text(result!.summary,
                        style: const TextStyle(
                            color: _kText,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            height: 1.4)),
                    const SizedBox(height: 6),
                    Text('${v.t('verified_at')} ${_formatDate(result!.checkedAt)}',
                        style: const TextStyle(color: _kFaint, fontSize: 10)),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (result!.eastAfricaVisaEligible)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _kYellow.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _kYellow),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.auto_awesome, color: _kOrange, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(v.t('eatv'),
                        style: const TextStyle(
                            color: _kText, fontSize: 11, height: 1.4)),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16),
        for (final country in result!.results)
          _ResultCard(result: country),
        const SizedBox(height: 80),
      ],
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result});
  final VisaResult result;

  @override
  Widget build(BuildContext context) {
    final v = _V.of(context);
    final color = result.eligible ? _kGreen : _kRed;
    final dest = CountryInfo.byIso2(result.destination.iso2);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.08),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(13)),
            ),
            child: Row(
              children: [
                Text(dest?.flag ?? '🌍',
                    style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(result.countryName,
                          style: const TextStyle(
                              color: _kText,
                              fontSize: 16,
                              fontWeight: FontWeight.bold)),
                      Text('${result.visaType.emoji} ${result.visaType.label}',
                          style: TextStyle(
                              color: color,
                              fontSize: 11,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    result.eligible ? v.t('eligible') : v.t('not_eligible'),
                    style: TextStyle(
                        color: color,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.3),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _InfoChip(
                          label: v.t('delay'),
                          value: result.processingTime,
                          icon: Icons.schedule),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _InfoChip(
                          label: v.t('cost'),
                          value: result.cost,
                          icon: Icons.attach_money),
                    ),
                    if (result.stayLimitDays != null) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: _InfoChip(
                            label: v.t('stay_max'),
                            value: '${result.stayLimitDays} j',
                            icon: Icons.calendar_today),
                      ),
                    ],
                  ],
                ),
                if (result.groupVisaInfo != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _kCyan.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _kCyan.withOpacity(0.3)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.info_outline,
                            color: _kCyan, size: 14),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(result.groupVisaInfo!,
                              style: const TextStyle(
                                  color: _kText, fontSize: 11, height: 1.3)),
                        ),
                      ],
                    ),
                  ),
                ],
                if (result.requiredDocuments.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(v.t('docs_required'),
                      style: const TextStyle(
                          color: _kGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  for (final d in result.requiredDocuments)
                    _bullet(d, _kGreen),
                ],
                if (result.steps.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(v.t('steps'),
                      style: const TextStyle(
                          color: _kGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  for (var i = 0; i < result.steps.length; i++)
                    _step(i + 1, result.steps[i]),
                ],
                if (result.warnings.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(v.t('warnings'),
                      style: const TextStyle(
                          color: _kRed,
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  for (final w in result.warnings)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.warning_amber,
                              color: _kRed, size: 12),
                          const SizedBox(width: 4),
                          Expanded(
                              child: Text(w,
                                  style: const TextStyle(
                                      color: _kMuted,
                                      fontSize: 11,
                                      height: 1.3))),
                        ],
                      ),
                    ),
                ],
                if (result.officialUrl.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => launchUrl(Uri.parse(result.officialUrl),
                          mode: LaunchMode.externalApplication),
                      icon: const Icon(Icons.open_in_new, size: 14),
                      label: Text(v.t('official_site')),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _kGreen,
                        side: const BorderSide(color: _kGreen),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bullet(String text, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 5),
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
              child: Text(text,
                  style: const TextStyle(
                      color: _kText, fontSize: 12, height: 1.35))),
        ],
      ),
    );
  }

  Widget _step(int n, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration:
                const BoxDecoration(color: _kGreen, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text('$n',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 8),
          Expanded(
              child: Text(text,
                  style: const TextStyle(
                      color: _kText, fontSize: 12, height: 1.35))),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: _kFaint),
              const SizedBox(width: 4),
              Text(label,
                  style: const TextStyle(
                      color: _kFaint, fontSize: 9, letterSpacing: 0.3)),
            ],
          ),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  color: _kText,
                  fontSize: 12,
                  fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📚 ONGLET GUIDES
// ═══════════════════════════════════════════════════════════════════════════

class _GuidesTab extends StatelessWidget {
  const _GuidesTab();

  @override
  Widget build(BuildContext context) {
    final v = _V.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(v.t('guides_title'),
            style: const TextStyle(
                color: _kText, fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        for (final dest in DestinationCountry.values)
          _GuideCard(
            flag: dest.flag,
            country: dest.label,
            capital: dest.capital,
            url: dest.officialUrl,
          ),
        const SizedBox(height: 20),
        Text(v.t('common_visa'),
            style: const TextStyle(
                color: _kText, fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFF9DB), Color(0xFFFFF0B3)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _kYellow),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.auto_awesome, color: _kOrange, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(v.t('eatv_title'),
                        style: const TextStyle(
                            color: _kText,
                            fontSize: 14,
                            fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(v.t('eatv_desc'),
                  style: const TextStyle(
                      color: _kText, fontSize: 12, height: 1.4)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _Tag(text: v.t('tag_100'), color: _kGreen),
                  _Tag(text: v.t('tag_90'), color: _kCyan),
                  _Tag(text: v.t('tag_5'), color: _kOrange),
                  _Tag(text: v.t('tag_multi'), color: _kLime),
                ],
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => launchUrl(
                    Uri.parse('https://www.eac.int/east-african-tourist-visa'),
                    mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.open_in_new, size: 14),
                label: Text(v.t('eatv_site')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _kGreen,
                  side: const BorderSide(color: _kGreen),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(v.t('reminders'),
            style: const TextStyle(
                color: _kText, fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        _ReminderTile(
          icon: Icons.vaccines,
          title: v.t('rem_vaccine_t'),
          subtitle: v.t('rem_vaccine_s'),
          color: _kRed,
        ),
        _ReminderTile(
          icon: Icons.health_and_safety,
          title: v.t('rem_malaria_t'),
          subtitle: v.t('rem_malaria_s'),
          color: _kOrange,
        ),
        _ReminderTile(
          icon: Icons.shield,
          title: v.t('rem_insurance_t'),
          subtitle: v.t('rem_insurance_s'),
          color: _kCyan,
        ),
        _ReminderTile(
          icon: Icons.event_seat,
          title: v.t('rem_ticket_t'),
          subtitle: v.t('rem_ticket_s'),
          color: _kGreen,
        ),
        const SizedBox(height: 80),
      ],
    );
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({
    required this.flag,
    required this.country,
    required this.capital,
    required this.url,
  });
  final String flag;
  final String country;
  final String capital;
  final String url;

  @override
  Widget build(BuildContext context) {
    final v = _V.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kLine),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Text(flag, style: const TextStyle(fontSize: 32)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(country,
                    style: const TextStyle(
                        color: _kText,
                        fontSize: 15,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text('${v.t('capital')} : $capital',
                    style: const TextStyle(color: _kMuted, fontSize: 11)),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: () => launchUrl(Uri.parse(url),
                mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.open_in_new, size: 13),
            label: Text(v.t('official'),
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.bold)),
            style: OutlinedButton.styleFrom(
              foregroundColor: _kGreen,
              side: const BorderSide(color: _kGreen),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(text,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}

class _ReminderTile extends StatelessWidget {
  const _ReminderTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: _kText,
                        fontSize: 13,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: const TextStyle(color: _kMuted, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🕓 SHEET HISTORIQUE (ASYNC depuis Supabase)
// ═══════════════════════════════════════════════════════════════════════════

class _HistorySheet extends StatefulWidget {
  const _HistorySheet({required this.svc});
  final VisaEligibilityService svc;

  @override
  State<_HistorySheet> createState() => _HistorySheetState();
}

class _HistorySheetState extends State<_HistorySheet> {
  List<Map<String, dynamic>>? _items;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await widget.svc.getHistory();
      if (!mounted) return;
      setState(() {
        _items = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = _V.of(context);
    final items = _items ?? [];
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Icon(Icons.history, color: _kGreen, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(v.t('history_title'),
                      style: const TextStyle(
                          color: _kText,
                          fontSize: 14,
                          fontWeight: FontWeight.bold)),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh,
                      color: _kMuted, size: 18),
                  onPressed: _loading ? null : _load,
                ),
                if (items.isNotEmpty)
                  TextButton(
                    onPressed: () async {
                      await widget.svc.clearHistory();
                      _load();
                    },
                    child: Text(v.t('history_clear'),
                        style: const TextStyle(color: _kRed, fontSize: 12)),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: _kLine),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: _kGreen))
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text('$_error',
                              style: const TextStyle(color: _kRed),
                              textAlign: TextAlign.center),
                        ),
                      )
                    : items.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(v.t('history_empty'),
                                  style: const TextStyle(
                                      color: _kFaint, fontSize: 13),
                                  textAlign: TextAlign.center),
                            ),
                          )
                        : ListView.builder(
                            itemCount: items.length,
                            itemBuilder: (context, i) {
                              final r = items[i];
                              final createdAt = r['created_at'];
                              final date = createdAt is int
                                  ? DateTime.fromMillisecondsSinceEpoch(
                                      createdAt)
                                  : DateTime.tryParse('${createdAt ?? ''}') ??
                                      DateTime.now();
                              final natIso = '${r['nationality'] ?? ''}';
                              final nat = CountryInfo.byIso2(natIso);
                              final stayDays = r['stay_days'] ?? 0;
                              return ListTile(
                                contentPadding:
                                    const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 4),
                                leading: CircleAvatar(
                                  backgroundColor:
                                      _kGreen.withOpacity(0.15),
                                  child: Text(nat?.flag ?? '🌍',
                                      style:
                                          const TextStyle(fontSize: 18)),
                                ),
                                title: Text(
                                    '${nat?.nameFr ?? natIso} · ${stayDays}j',
                                    style: const TextStyle(
                                        color: _kText,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600)),
                                subtitle: Text(_formatDate(date),
                                    style: const TextStyle(
                                        color: _kFaint, fontSize: 11)),
                                trailing: const Icon(Icons.chevron_right,
                                    color: _kFaint, size: 18),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🤖 SHEET ASSISTANT (branché sur Supabase Edge Function + IA)
// ═══════════════════════════════════════════════════════════════════════════

class _AssistantSheet extends ConsumerStatefulWidget {
  const _AssistantSheet({required this.svc, this.nationality});
  final VisaEligibilityService svc;
  final CountryInfo? nationality;

  @override
  ConsumerState<_AssistantSheet> createState() => _AssistantSheetState();
}

class _AssistantSheetState extends ConsumerState<_AssistantSheet> {
  final _msgCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _sending = false;
  bool _faqExpanded = false;

  Future<void> _send() async {
    final v = _V.of(context);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _sending = true);
    HapticFeedback.mediumImpact();
    try {
      await widget.svc.submitAssistanceRequest(
        message: _msgCtrl.text.trim(),
        nationality: widget.nationality?.iso2 ?? 'XX',
        email: _emailCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: _kGreen,
        content: Text(v.t('assistant_success'),
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w600)),
        behavior: SnackBarBehavior.floating,
      ));
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: _kRed,
        content: Text('${v.t('assistant_error')} : $e',
            style: const TextStyle(color: Colors.white)),
      ));
    }
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = _V.of(context);
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 4),
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _kGreen.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.support_agent,
                        color: _kGreen, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(v.t('assistant_title'),
                            style: const TextStyle(
                                color: _kText,
                                fontSize: 14,
                                fontWeight: FontWeight.bold)),
                        Text(v.t('assistant_sub'),
                            style: const TextStyle(
                                color: _kFaint, fontSize: 11)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // ─── FAQ rapide (accordéon) ───
              InkWell(
                onTap: () => setState(() => _faqExpanded = !_faqExpanded),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.help_outline,
                          color: _kGreen, size: 16),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text('FAQ',
                            style: TextStyle(
                                color: _kText,
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold)),
                      ),
                      Icon(
                          _faqExpanded
                              ? Icons.expand_less
                              : Icons.expand_more,
                          color: _kFaint),
                    ],
                  ),
                ),
              ),
              if (_faqExpanded) ...[
                const SizedBox(height: 8),
                for (var i = 1; i <= 6; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(v.t('faq_${i}_q'),
                              style: const TextStyle(
                                  color: _kText,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(v.t('faq_${i}_a'),
                              style: const TextStyle(
                                  color: _kMuted,
                                  fontSize: 11,
                                  height: 1.35)),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: v.t('assistant_email'),
                  prefixIcon:
                      const Icon(Icons.email_outlined, color: _kGreen),
                  border: const OutlineInputBorder(),
                  enabledBorder: const OutlineInputBorder(
                      borderSide: BorderSide(color: _kLine)),
                ),
                validator: (val) {
                  if (val == null || val.isEmpty) return 'Email requis';
                  if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(val)) {
                    return 'Email invalide';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: v.t('assistant_phone'),
                  prefixIcon: const Icon(Icons.phone, color: _kGreen),
                  hintText: '+33 6 12 34 56 78',
                  border: const OutlineInputBorder(),
                  enabledBorder: const OutlineInputBorder(
                      borderSide: BorderSide(color: _kLine)),
                ),
                validator: (val) {
                  if (val == null || val.isEmpty) return 'Téléphone requis';
                  if (val.replaceAll(RegExp(r'[^0-9]'), '').length < 8) {
                    return 'Numéro invalide';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _msgCtrl,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: v.t('assistant_message'),
                  hintText: v.t('assistant_message_hint'),
                  alignLabelWithHint: true,
                  border: const OutlineInputBorder(),
                  enabledBorder: const OutlineInputBorder(
                      borderSide: BorderSide(color: _kLine)),
                ),
                validator: (val) {
                  if (val == null || val.trim().length < 10) {
                    return 'Min. 10 caractères';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _sending ? null : _send,
                  icon: _sending
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.send),
                  label: Text(
                      _sending ? v.t('assistant_sending') : v.t('assistant_send')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    textStyle: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _kYellow.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _kYellow),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        color: _kOrange, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(v.t('assistant_disclaimer'),
                          style: const TextStyle(
                              color: _kText, fontSize: 11, height: 1.3)),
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
// 🧱 UTILITAIRES
// ═══════════════════════════════════════════════════════════════════════════

String _formatDate(DateTime d) {
  try {
    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/'
        '${d.year} ${d.hour.toString().padLeft(2, '0')}:'
        '${d.minute.toString().padLeft(2, '0')}';
  } catch (_) {
    return d.toString();
  }
}
