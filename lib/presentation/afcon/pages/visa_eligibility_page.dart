// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/visa_eligibility_page.dart
// 🛂 PAGE VISA CAN 2027 — 195 pays · design clair officiel (verre dépoli)
// ─ Hero banner auto-scroll (photos admin) · 5 langues (EN FR SW PT AR) + RTL
// ─ Onglets : Formulaire · Résultats · Process · Documents · Vols · Guides
// ─ Résultats : affichage local immédiat, puis vérification Tavily → Mistral
//   (badge « Vérifié », sources, analyse) ; 4 modes, coûts, visa commun, EATV
// ─ Vols : prix affichés directement (estimation instantanée, recherche
//   automatique, offres live, prix par date, comparateurs)
// ─ Process : suivi en 7 étapes (table visa_process)
// ─ Documents : stockage privé (bucket visa_documents)
// ─ Historique + Assistant IA conservés
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/afcon_hero_settings.dart';
import '../core/visa_rules.dart';
import '../models/visa_models.dart';
import '../services/flight_search_service.dart';
import '../services/visa_eligibility_service.dart';
import '../widgets/afcon_hero_admin_sheet.dart';
import '../widgets/afcon_ui_kit.dart';
import 'visa_admin_page.dart';

const _green = AfcColors.green;
const _text = AfcColors.text;
const _muted = AfcColors.muted;
const _faint = AfcColors.faint;
const _line = AfcColors.line;
const _red = AfcColors.red;
const _yellow = AfcColors.yellow;
const _orange = AfcColors.orange;
const _cyan = AfcColors.cyan;
const _lime = AfcColors.lime;
const _blue = Color(0xFF1565C0);

Color _modeColor(VisaMode m) {
  switch (m) {
    case VisaMode.free:
      return _green;
    case VisaMode.arrival:
      return _cyan;
    case VisaMode.online:
      return _blue;
    case VisaMode.embassy:
      return _orange;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌍 TRADUCTIONS (EN · FR · SW · PT · AR)
// ═══════════════════════════════════════════════════════════════════════════

const AfcStrings _visaStrings = {
  'en': {
    'title': 'Visa Eligibility CAN 2027', 'history': 'History', 'admin': 'Admin', 'assistant': 'Assistant', 'banner': '⚠️ 100% free assistance, no payment accepted',
    'tab_form': 'Form', 'tab_results': 'Results', 'tab_guides': 'Guides', 'info_personal': 'Personal information', 'info_travel': 'Travel details',
    'nationality': 'Nationality', 'residence': 'Country of residence', 'purpose': 'Purpose of travel', 'stay_days': 'Length of stay',
    'passport': 'Passport valid 6+ months', 'passport_sub': 'Required for travel', 'check': 'Check my eligibility', 'checking': 'Checking…',
    'select_country': 'Select…', 'search_country': 'Search country (name, ISO2, ISO3)…', 'countries_count': '{n} countries', 'results_count': '{n} result{s}',
    'summary': 'Summary', 'verified_at': 'Checked on', 'eatv': "💡 East Africa Tourist Visa (EATV): 100 USD · KE + UG + RW · 90 days, multi-entry. Tanzania is NOT included. Worth it mainly if you add Rwanda (Kenya + Uganda permits alone ≈ 85 USD). Check availability since Kenya's eTA switch.",
    'eligible': 'ELIGIBLE', 'not_eligible': 'NOT ELIGIBLE', 'delay': 'Processing', 'cost': 'Cost', 'stay_max': 'Max stay',
    'docs_required': '📄 Required documents', 'steps': '🚀 Steps to follow', 'warnings': '⚠️ Warnings', 'official_site': 'Official site',
    'empty_results': 'Fill out the form to check your eligibility', 'error_nationality': 'Select your nationality and residence',
    'guides_title': 'Official CAN 2027 guides', 'capital': 'Capital', 'official': 'Official', 'common_visa': 'Common visa',
    'eatv_title': 'East Africa Tourist Visa (EATV)', 'eatv_desc': 'A single visa for 3 countries: Kenya, Uganda, Rwanda (Tanzania and Burundi are not included). Useful for supporters combining these countries.',
    'tag_100': '100 USD', 'tag_90': '90 days', 'tag_5': '3 countries', 'tag_multi': 'Multi-entry', 'eatv_site': 'EAC official site', 'reminders': 'Important reminders',
    'rem_vaccine_t': 'Yellow fever vaccination', 'rem_vaccine_s': 'International certificate required', 'rem_malaria_t': 'Malaria prophylaxis', 'rem_malaria_s': 'Recommended for all 3 host countries',
    'rem_insurance_t': 'Travel insurance', 'rem_insurance_s': 'Strongly recommended (repatriation included)', 'rem_ticket_t': 'Match ticket', 'rem_ticket_s': 'Print your CAN 2027 ticket confirmation',
    'history_title': 'Check history', 'history_empty': 'No checks in history.', 'history_clear': 'Clear',
    'assistant_title': 'Visa Assistant', 'assistant_sub': 'Ask your question · Answer in 24h', 'assistant_email': 'Email', 'assistant_phone': 'Phone (WhatsApp preferred)',
    'assistant_message': 'Your question', 'assistant_message_hint': 'Describe your situation in detail…', 'assistant_send': 'Send message', 'assistant_sending': 'Sending…',
    'assistant_success': '✅ Message sent! An assistant will reply within 24h.', 'assistant_error': 'Error', 'assistant_disclaimer': 'This service is informational. Final decisions belong to consular authorities.',
    'faq_1_q': 'Which visa to attend CAN 2027 matches?', 'faq_1_a': 'Standard tourist visa for most nationalities. Some countries have visa exemption or visa on arrival. Check your eligibility with the form.',
    'faq_2_q': 'What is the East Africa Tourist Visa?', 'faq_2_a': 'A single visa (~100 USD) valid 90 days for Kenya, Uganda and Rwanda (not Tanzania). Useful for multi-country supporters.',
    'faq_3_q': 'Do I need a yellow fever certificate?', 'faq_3_a': 'Uganda requires it from all travellers. Kenya and Tanzania require it if you arrive from or transit a risk country; it is recommended anyway.',
    'faq_4_q': 'When should I apply for the visa?', 'faq_4_a': 'At least 2 to 4 weeks before departure. Some e-visas are issued within 3 to 5 working days.',
    'faq_5_q': 'Is the service paid?', 'faq_5_a': 'No, this service is 100% free. No payment will ever be requested. Official visa fees are paid directly on government sites.',
    'faq_6_q': 'What to do if my visa is refused?', 'faq_6_a': 'Contact the embassy or consulate of the country. Check the reasons for refusal and appeal options. Never pay an unofficial intermediary.',
  },
  'fr': {
    'title': 'Éligibilité Visa CAN 2027', 'history': 'Historique', 'admin': 'Admin', 'assistant': 'Assistant', 'banner': '⚠️ Assistance 100% gratuite, aucun paiement accepté',
    'tab_form': 'Formulaire', 'tab_results': 'Résultats', 'tab_guides': 'Guides', 'info_personal': 'Informations personnelles', 'info_travel': 'Détails du voyage',
    'nationality': 'Nationalité', 'residence': 'Pays de résidence', 'purpose': 'Motif du voyage', 'stay_days': 'Durée du séjour',
    'passport': 'Passeport valide 6+ mois', 'passport_sub': 'Obligatoire pour voyager', 'check': 'Vérifier mon éligibilité', 'checking': 'Vérification…',
    'select_country': 'Sélectionner…', 'search_country': 'Rechercher un pays (nom, ISO2, ISO3)…', 'countries_count': '{n} pays', 'results_count': '{n} résultat{s}',
    'summary': 'Résumé', 'verified_at': 'Vérifié le', 'eatv': "💡 East Africa Tourist Visa (EATV) : 100 USD · KE + UG + RW · 90 jours, multi-entrées. La Tanzanie n'est PAS incluse. Surtout utile si vous ajoutez le Rwanda (Kenya + Ouganda seuls ≈ 85 USD). Vérifiez sa disponibilité depuis l'eTA kényane.",
    'eligible': 'ÉLIGIBLE', 'not_eligible': 'NON ÉLIGIBLE', 'delay': 'Délai', 'cost': 'Coût', 'stay_max': 'Séjour max',
    'docs_required': '📄 Documents requis', 'steps': '🚀 Étapes à suivre', 'warnings': '⚠️ Avertissements', 'official_site': 'Site officiel',
    'empty_results': 'Remplissez le formulaire pour vérifier votre éligibilité', 'error_nationality': 'Sélectionnez votre nationalité et résidence',
    'guides_title': 'Guides officiels CAN 2027', 'capital': 'Capitale', 'official': 'Officiel', 'common_visa': 'Visa commun',
    'eatv_title': 'East Africa Tourist Visa (EATV)', 'eatv_desc': "Un visa unique pour 3 pays : Kenya, Ouganda, Rwanda (Tanzanie et Burundi non inclus). Utile pour les supporters qui combinent ces pays.",
    'tag_100': '100 USD', 'tag_90': '90 jours', 'tag_5': '3 pays', 'tag_multi': 'Multi-entrées', 'eatv_site': 'Site officiel EAC', 'reminders': 'Rappels importants',
    'rem_vaccine_t': 'Vaccination fièvre jaune', 'rem_vaccine_s': 'Certificat international obligatoire', 'rem_malaria_t': 'Prophylaxie paludisme', 'rem_malaria_s': 'Recommandée pour les 3 pays hôtes',
    'rem_insurance_t': 'Assurance voyage', 'rem_insurance_s': 'Fortement recommandée (rapatriement inclus)', 'rem_ticket_t': 'Billet de match', 'rem_ticket_s': 'Imprimez votre confirmation CAN 2027',
    'history_title': 'Historique des vérifications', 'history_empty': "Aucune vérification dans l'historique.", 'history_clear': 'Effacer',
    'assistant_title': 'Assistant Visa', 'assistant_sub': 'Posez votre question · Réponse sous 24h', 'assistant_email': 'Email', 'assistant_phone': 'Téléphone (WhatsApp de préférence)',
    'assistant_message': 'Votre question', 'assistant_message_hint': 'Décrivez votre situation en détail…', 'assistant_send': 'Envoyer le message', 'assistant_sending': 'Envoi…',
    'assistant_success': '✅ Message envoyé ! Un assistant vous répondra sous 24h.', 'assistant_error': 'Erreur', 'assistant_disclaimer': 'Ce service est informatif. Les décisions finales appartiennent aux autorités consulaires.',
    'faq_1_q': 'Quel visa pour assister aux matchs CAN 2027 ?', 'faq_1_a': "Visa touristique standard pour la plupart des nationalités. Certains pays bénéficient d'exemption ou visa à l'arrivée. Vérifiez votre éligibilité avec le formulaire.",
    'faq_2_q': "Qu'est-ce que le East Africa Tourist Visa ?", 'faq_2_a': 'Un visa unique (~100 USD) valable 90 jours pour Kenya, Ouganda et Rwanda (pas la Tanzanie). Utile pour les supporters multi-pays.',
    'faq_3_q': 'Faut-il un certificat de fièvre jaune ?', 'faq_3_a': "L'Ouganda l'exige de tous les voyageurs. Kenya et Tanzanie l'exigent si vous venez ou transitez par un pays à risque ; il est recommandé dans tous les cas.",
    'faq_4_q': 'Quand demander le visa ?', 'faq_4_a': 'Au moins 2 à 4 semaines avant le départ. Certains e-visas sont délivrés en 3 à 5 jours ouvrés.',
    'faq_5_q': 'Le service est-il payant ?', 'faq_5_a': 'Non, 100 % gratuit. Aucun paiement demandé. Les frais de visa officiels sont payés sur les sites gouvernementaux.',
    'faq_6_q': 'Que faire si mon visa est refusé ?', 'faq_6_a': "Contactez l'ambassade ou le consulat. Vérifiez les motifs de refus et possibilités de recours. Ne payez jamais un intermédiaire non officiel.",
  },
  'sw': {
    'title': 'Ustahiki wa Visa CAN 2027', 'history': 'Historia', 'admin': 'Msimamizi', 'assistant': 'Msaidizi', 'banner': '⚠️ Usaidizi wa bure 100%, hakuna malipo yanayokubaliwa',
    'tab_form': 'Fomu', 'tab_results': 'Matokeo', 'tab_guides': 'Mwongozo', 'info_personal': 'Taarifa binafsi', 'info_travel': 'Maelezo ya safari',
    'nationality': 'Uraia', 'residence': 'Nchi ya makazi', 'purpose': 'Madhumuni ya safari', 'stay_days': 'Muda wa kukaa',
    'passport': 'Pasipoti halali miezi 6+', 'passport_sub': 'Inahitajika kwa kusafiri', 'check': 'Angalia ustahiki wangu', 'checking': 'Inakagua…',
    'select_country': 'Chagua…', 'search_country': 'Tafuta nchi (jina, ISO2, ISO3)…', 'countries_count': 'Nchi {n}', 'results_count': 'Matokeo {n}',
    'summary': 'Muhtasari', 'verified_at': 'Imekaguliwa', 'eatv': '💡 East Africa Tourist Visa (EATV): 100 USD · KE + UG + RW · siku 90, maingizo mengi. Tanzania HAIMO. Inafaa zaidi ukiongeza Rwanda (Kenya + Uganda peke yake ≈ 85 USD). Thibitisha upatikanaji tangu eTA ya Kenya.',
    'eligible': 'INASTAHIKI', 'not_eligible': 'HAISTAHIKI', 'delay': 'Muda', 'cost': 'Gharama', 'stay_max': 'Upeo',
    'docs_required': '📄 Hati zinazohitajika', 'steps': '🚀 Hatua za kufuata', 'warnings': '⚠️ Maonyo', 'official_site': 'Tovuti rasmi',
    'empty_results': 'Jaza fomu ili kuangalia ustahiki wako', 'error_nationality': 'Chagua uraia na makazi yako',
    'guides_title': 'Mwongozo rasmi wa CAN 2027', 'capital': 'Mji mkuu', 'official': 'Rasmi', 'common_visa': 'Visa ya kawaida',
    'eatv_title': 'East Africa Tourist Visa (EATV)', 'eatv_desc': 'Visa moja kwa nchi 3: Kenya, Uganda, Rwanda (Tanzania na Burundi hazimo).',
    'tag_100': '100 USD', 'tag_90': 'siku 90', 'tag_5': 'nchi 3', 'tag_multi': 'Maingizo mengi', 'eatv_site': 'Tovuti rasmi ya EAC', 'reminders': 'Vikumbusho muhimu',
    'rem_vaccine_t': 'Chanjo ya homa ya manjano', 'rem_vaccine_s': 'Cheti cha kimataifa kinahitajika', 'rem_malaria_t': 'Dawa za malaria', 'rem_malaria_s': 'Inapendekezwa kwa nchi zote 3',
    'rem_insurance_t': 'Bima ya safari', 'rem_insurance_s': 'Inapendekezwa sana', 'rem_ticket_t': 'Tikiti ya mechi', 'rem_ticket_s': 'Chapisha uthibitisho wako wa CAN 2027',
    'history_title': 'Historia ya ukaguzi', 'history_empty': 'Hakuna ukaguzi katika historia.', 'history_clear': 'Futa',
    'assistant_title': 'Msaidizi wa Visa', 'assistant_sub': 'Uliza swali lako · Jibu ndani ya saa 24', 'assistant_email': 'Barua pepe', 'assistant_phone': 'Simu (WhatsApp inapendekezwa)',
    'assistant_message': 'Swali lako', 'assistant_message_hint': 'Eleza hali yako kwa undani…', 'assistant_send': 'Tuma ujumbe', 'assistant_sending': 'Inatuma…',
    'assistant_success': '✅ Ujumbe umetumwa! Msaidizi atajibu ndani ya saa 24.', 'assistant_error': 'Hitilafu', 'assistant_disclaimer': 'Huduma hii ni ya kutoa taarifa tu.',
    'faq_1_q': 'Visa gani kwa mechi za CAN 2027?', 'faq_1_a': 'Visa ya kawaida ya utalii kwa uraia mwingi.',
    'faq_2_q': 'East Africa Tourist Visa ni nini?', 'faq_2_a': 'Visa moja (~100 USD) halali siku 90 kwa Kenya, Uganda na Rwanda (si Tanzania).',
    'faq_3_q': 'Je, ninahitaji cheti cha homa ya manjano?', 'faq_3_a': 'Uganda inakihitaji kwa wote. Kenya na Tanzania zinakihitaji ukitoka nchi hatarishi; kinapendekezwa kila wakati.',
    'faq_4_q': 'Niombe lini visa?', 'faq_4_a': 'Angalau wiki 2-4 kabla ya safari.',
    'faq_5_q': 'Je, huduma ni ya kulipwa?', 'faq_5_a': 'Hapana, bure 100%.',
    'faq_6_q': 'Nifanye nini ikiwa visa imekataliwa?', 'faq_6_a': 'Wasiliana na ubalozi au konseli.',
  },
  'pt': {
    'title': 'Elegibilidade Visto CAN 2027', 'history': 'Histórico', 'admin': 'Admin', 'assistant': 'Assistente', 'banner': '⚠️ Assistência 100% gratuita, sem pagamentos aceites',
    'tab_form': 'Formulário', 'tab_results': 'Resultados', 'tab_guides': 'Guias', 'info_personal': 'Informações pessoais', 'info_travel': 'Detalhes da viagem',
    'nationality': 'Nacionalidade', 'residence': 'País de residência', 'purpose': 'Motivo da viagem', 'stay_days': 'Duração da estadia',
    'passport': 'Passaporte válido 6+ meses', 'passport_sub': 'Obrigatório para viajar', 'check': 'Verificar elegibilidade', 'checking': 'A verificar…',
    'select_country': 'Selecionar…', 'search_country': 'Pesquisar país (nome, ISO2, ISO3)…', 'countries_count': '{n} países', 'results_count': '{n} resultado{s}',
    'summary': 'Resumo', 'verified_at': 'Verificado em', 'eatv': '💡 East Africa Tourist Visa (EATV): 100 USD · KE + UG + RW · 90 dias, múltiplas entradas. A Tanzânia NÃO está incluída. Vale a pena sobretudo se incluir o Ruanda (Quénia + Uganda sozinhos ≈ 85 USD). Confirme a disponibilidade desde o eTA queniano.',
    'eligible': 'ELEGÍVEL', 'not_eligible': 'NÃO ELEGÍVEL', 'delay': 'Prazo', 'cost': 'Custo', 'stay_max': 'Estadia máx',
    'docs_required': '📄 Documentos necessários', 'steps': '🚀 Passos a seguir', 'warnings': '⚠️ Avisos', 'official_site': 'Site oficial',
    'empty_results': 'Preencha o formulário para verificar a sua elegibilidade', 'error_nationality': 'Selecione nacionalidade e residência',
    'guides_title': 'Guias oficiais CAN 2027', 'capital': 'Capital', 'official': 'Oficial', 'common_visa': 'Visto comum',
    'eatv_title': 'East Africa Tourist Visa (EATV)', 'eatv_desc': 'Um visto único para 3 países: Quénia, Uganda, Ruanda (Tanzânia e Burundi não incluídos).',
    'tag_100': '100 USD', 'tag_90': '90 dias', 'tag_5': '3 países', 'tag_multi': 'Múltiplas entradas', 'eatv_site': 'Site oficial EAC', 'reminders': 'Lembretes importantes',
    'rem_vaccine_t': 'Vacinação febre amarela', 'rem_vaccine_s': 'Certificado internacional obrigatório', 'rem_malaria_t': 'Profilaxia malária', 'rem_malaria_s': 'Recomendada para os 3 países',
    'rem_insurance_t': 'Seguro de viagem', 'rem_insurance_s': 'Altamente recomendado', 'rem_ticket_t': 'Bilhete de jogo', 'rem_ticket_s': 'Imprima a sua confirmação CAN 2027',
    'history_title': 'Histórico de verificações', 'history_empty': 'Sem verificações no histórico.', 'history_clear': 'Limpar',
    'assistant_title': 'Assistente Visto', 'assistant_sub': 'Faça a sua pergunta · Resposta em 24h', 'assistant_email': 'Email', 'assistant_phone': 'Telefone (WhatsApp preferível)',
    'assistant_message': 'A sua pergunta', 'assistant_message_hint': 'Descreva a sua situação em detalhe…', 'assistant_send': 'Enviar mensagem', 'assistant_sending': 'A enviar…',
    'assistant_success': '✅ Mensagem enviada! Um assistente responderá em 24h.', 'assistant_error': 'Erro', 'assistant_disclaimer': 'Este serviço é informativo.',
    'faq_1_q': 'Que visto para os jogos CAN 2027?', 'faq_1_a': 'Visto turístico padrão para a maioria das nacionalidades.',
    'faq_2_q': 'O que é o East Africa Tourist Visa?', 'faq_2_a': 'Um visto único (~100 USD) válido 90 dias para Quénia, Uganda e Ruanda (não Tanzânia).',
    'faq_3_q': 'Preciso de certificado de febre amarela?', 'faq_3_a': 'O Uganda exige-o a todos. Quénia e Tanzânia exigem-no se vier de um país de risco; é sempre recomendado.',
    'faq_4_q': 'Quando pedir o visto?', 'faq_4_a': 'Pelo menos 2 a 4 semanas antes da partida.',
    'faq_5_q': 'O serviço é pago?', 'faq_5_a': 'Não, 100% gratuito.',
    'faq_6_q': 'E se o visto for recusado?', 'faq_6_a': 'Contacte a embaixada ou consulado.',
  },
  'ar': {
    'title': 'أهلية تأشيرة كأس إفريقيا 2027', 'history': 'السجل', 'admin': 'المسؤول', 'assistant': 'المساعد', 'banner': '⚠️ مساعدة مجانية 100%، لا تُقبل المدفوعات',
    'tab_form': 'النموذج', 'tab_results': 'النتائج', 'tab_guides': 'الأدلة', 'info_personal': 'المعلومات الشخصية', 'info_travel': 'تفاصيل السفر',
    'nationality': 'الجنسية', 'residence': 'بلد الإقامة', 'purpose': 'سبب السفر', 'stay_days': 'مدة الإقامة',
    'passport': 'جواز سفر صالح 6+ أشهر', 'passport_sub': 'مطلوب للسفر', 'check': 'التحقق من أهليتي', 'checking': 'جاري التحقق…',
    'select_country': 'اختر…', 'search_country': 'ابحث عن دولة (الاسم، ISO2، ISO3)…', 'countries_count': '{n} دولة', 'results_count': '{n} نتيجة',
    'summary': 'الملخص', 'verified_at': 'تم التحقق في', 'eatv': '💡 تأشيرة شرق أفريقيا السياحية (EATV): 100 دولار · كينيا + أوغندا + رواندا · 90 يوم، دخول متعدد. تنزانيا غير مشمولة. مفيدة خاصة إذا أضفت رواندا (كينيا + أوغندا وحدهما ≈ 85 دولار). تحقق من توفرها بعد نظام eTA الكيني.',
    'eligible': 'مؤهل', 'not_eligible': 'غير مؤهل', 'delay': 'المدة', 'cost': 'التكلفة', 'stay_max': 'الحد الأقصى',
    'docs_required': '📄 المستندات المطلوبة', 'steps': '🚀 الخطوات', 'warnings': '⚠️ تحذيرات', 'official_site': 'الموقع الرسمي',
    'empty_results': 'املأ النموذج للتحقق من أهليتك', 'error_nationality': 'اختر جنسيتك وإقامتك',
    'guides_title': 'الأدلة الرسمية لكأس إفريقيا 2027', 'capital': 'العاصمة', 'official': 'رسمي', 'common_visa': 'تأشيرة مشتركة',
    'eatv_title': 'تأشيرة شرق أفريقيا السياحية', 'eatv_desc': 'تأشيرة واحدة لـ 3 دول: كينيا، أوغندا، رواندا (تنزانيا وبوروندي غير مشمولتين).',
    'tag_100': '100 دولار', 'tag_90': '90 يوم', 'tag_5': '3 دول', 'tag_multi': 'دخول متعدد', 'eatv_site': 'الموقع الرسمي لـ EAC', 'reminders': 'تذكيرات هامة',
    'rem_vaccine_t': 'لقاح الحمى الصفراء', 'rem_vaccine_s': 'الشهادة الدولية مطلوبة', 'rem_malaria_t': 'الوقاية من الملاريا', 'rem_malaria_s': 'موصى بها للدول الثلاث',
    'rem_insurance_t': 'تأمين السفر', 'rem_insurance_s': 'موصى به بشدة', 'rem_ticket_t': 'تذكرة المباراة', 'rem_ticket_s': 'اطبع تأكيد CAN 2027',
    'history_title': 'سجل التحقق', 'history_empty': 'لا توجد عمليات تحقق في السجل.', 'history_clear': 'مسح',
    'assistant_title': 'مساعد التأشيرة', 'assistant_sub': 'اطرح سؤالك · الرد خلال 24 ساعة', 'assistant_email': 'البريد الإلكتروني', 'assistant_phone': 'الهاتف (يفضل واتساب)',
    'assistant_message': 'سؤالك', 'assistant_message_hint': 'صف حالتك بالتفصيل…', 'assistant_send': 'إرسال الرسالة', 'assistant_sending': 'جاري الإرسال…',
    'assistant_success': '✅ تم الإرسال! سيرد المساعد خلال 24 ساعة.', 'assistant_error': 'خطأ', 'assistant_disclaimer': 'هذه الخدمة إعلامية فقط.',
    'faq_1_q': 'أي تأشيرة لحضور مباريات CAN 2027؟', 'faq_1_a': 'تأشيرة سياحية قياسية لمعظم الجنسيات.',
    'faq_2_q': 'ما هي تأشيرة شرق أفريقيا السياحية؟', 'faq_2_a': 'تأشيرة واحدة (~100 دولار) صالحة 90 يوم لكينيا وأوغندا ورواندا (ليس تنزانيا).',
    'faq_3_q': 'هل أحتاج شهادة الحمى الصفراء؟', 'faq_3_a': 'أوغندا تطلبها من الجميع. كينيا وتنزانيا تطلبانها إذا كنت قادمًا من بلد معرّض للخطر؛ موصى بها دائمًا.',
    'faq_4_q': 'متى أطلب التأشيرة؟', 'faq_4_a': 'على الأقل 2-4 أسابيع قبل المغادرة.',
    'faq_5_q': 'هل الخدمة مدفوعة؟', 'faq_5_a': 'لا، مجانية 100%.',
    'faq_6_q': 'ماذا لو رُفضت تأشيرتي؟', 'faq_6_a': 'تواصل مع السفارة أو القنصلية.',
  },
};

/// Hero, motifs, validations, Process, Documents.
const AfcStrings _visaStrings2 = {
  'en': {
    'official_caf': 'OFFICIAL · CAF', 'edit_hero': 'Edit hero banner photos (admin)', 'hero_sub': 'Visa & Entry',
    'tab_process': 'Process', 'tab_docs': 'Documents', 'p_match': 'Match attendance', 'p_tourism': 'Tourism', 'p_business': 'Business', 'p_family': 'Family visit', 'p_transit': 'Transit',
    'day': 'day', 'days': 'days', 'v_email_req': 'Email required', 'v_email_bad': 'Invalid email', 'v_phone_req': 'Phone required', 'v_phone_bad': 'Invalid number', 'v_msg_min': 'Min. 10 characters',
    'proc_title': 'Your visa process', 'proc_sub': 'Track each step from eligibility to departure', 'proc_progress': '{n}/{t} steps done', 'proc_dest': 'Destination',
    'proc_login': 'Sign in to sync your progress across devices.', 'proc_open_site': 'Open official site', 'proc_go_docs': 'Go to my documents', 'proc_done': 'Visa process complete — enjoy the tournament! 🎉',
    'ps_1_t': 'Check your eligibility', 'ps_1_d': 'Use the form to know which visa applies to your nationality.',
    'ps_2_t': 'Check your passport', 'ps_2_d': 'Valid at least 6 months after your return, with blank pages.',
    'ps_3_t': 'Prepare your documents', 'ps_3_d': 'Passport scan, photo, match ticket, accommodation, yellow fever certificate.',
    'ps_4_t': 'Apply online', 'ps_4_d': 'Only on the official government e-visa website.',
    'ps_5_t': 'Pay the official fee', 'ps_5_d': 'Fees are paid only on government sites. We never ask for payment.',
    'ps_6_t': 'Track your application', 'ps_6_d': 'Keep your reference number and check your emails.',
    'ps_7_t': 'Print and carry everything', 'ps_7_d': 'Visa, yellow fever certificate, match ticket and insurance.',
    'docs_title': 'My documents', 'docs_sub': 'Stored privately — only you can access them', 'docs_login': 'Sign in to store your documents securely.', 'docs_add': 'Add a document', 'docs_type': 'Document type',
    'dt_passport': 'Passport', 'dt_photo': 'Photo', 'dt_ticket': 'Match ticket', 'dt_vaccine': 'Yellow fever', 'dt_lodging': 'Accommodation', 'dt_insurance': 'Insurance', 'dt_other': 'Other',
    'docs_empty': 'No documents yet. Add your passport, photo and tickets.', 'docs_uploading': 'Uploading…', 'docs_uploaded': 'Document stored', 'docs_deleted': 'Document deleted',
    'docs_too_big': 'File too large (max 10 MB)', 'docs_bad_type': 'Unsupported format (PDF, JPG, PNG, WebP)', 'docs_open': 'Open', 'docs_delete': 'Delete', 'docs_delete_q': 'Delete this document?',
    'cancel': 'Cancel', 'docs_error': 'Storage error',
  },
  'fr': {
    'official_caf': 'OFFICIEL · CAF', 'edit_hero': 'Modifier les photos du hero banner (admin)', 'hero_sub': 'Visa & Entrée',
    'tab_process': 'Process', 'tab_docs': 'Documents', 'p_match': 'Assister à un match', 'p_tourism': 'Tourisme', 'p_business': 'Affaires', 'p_family': 'Visite familiale', 'p_transit': 'Transit',
    'day': 'jour', 'days': 'jours', 'v_email_req': 'Email requis', 'v_email_bad': 'Email invalide', 'v_phone_req': 'Téléphone requis', 'v_phone_bad': 'Numéro invalide', 'v_msg_min': 'Min. 10 caractères',
    'proc_title': 'Votre process visa', 'proc_sub': "Suivez chaque étape, de l'éligibilité au départ", 'proc_progress': '{n}/{t} étapes terminées', 'proc_dest': 'Destination',
    'proc_login': 'Connectez-vous pour synchroniser votre progression entre appareils.', 'proc_open_site': 'Ouvrir le site officiel', 'proc_go_docs': 'Aller à mes documents', 'proc_done': 'Process visa terminé — bon tournoi ! 🎉',
    'ps_1_t': 'Vérifier votre éligibilité', 'ps_1_d': "Utilisez le formulaire pour savoir quel visa s'applique à votre nationalité.",
    'ps_2_t': 'Contrôler votre passeport', 'ps_2_d': 'Valide au moins 6 mois après le retour, avec des pages vierges.',
    'ps_3_t': 'Préparer vos documents', 'ps_3_d': "Scan du passeport, photo, billet de match, hébergement, certificat de fièvre jaune.",
    'ps_4_t': 'Faire la demande en ligne', 'ps_4_d': 'Uniquement sur le site gouvernemental officiel du e-visa.',
    'ps_5_t': 'Payer les frais officiels', 'ps_5_d': 'Les frais se paient uniquement sur les sites gouvernementaux. Nous ne demandons jamais de paiement.',
    'ps_6_t': 'Suivre votre demande', 'ps_6_d': 'Conservez votre numéro de référence et surveillez vos emails.',
    'ps_7_t': 'Imprimer et emporter', 'ps_7_d': 'Visa, certificat de fièvre jaune, billet de match et assurance.',
    'docs_title': 'Mes documents', 'docs_sub': 'Stockés en privé — vous seul y avez accès', 'docs_login': 'Connectez-vous pour stocker vos documents en sécurité.', 'docs_add': 'Ajouter un document', 'docs_type': 'Type de document',
    'dt_passport': 'Passeport', 'dt_photo': 'Photo', 'dt_ticket': 'Billet de match', 'dt_vaccine': 'Fièvre jaune', 'dt_lodging': 'Hébergement', 'dt_insurance': 'Assurance', 'dt_other': 'Autre',
    'docs_empty': 'Aucun document. Ajoutez votre passeport, photo et billets.', 'docs_uploading': 'Envoi…', 'docs_uploaded': 'Document enregistré', 'docs_deleted': 'Document supprimé',
    'docs_too_big': 'Fichier trop volumineux (max 10 Mo)', 'docs_bad_type': 'Format non supporté (PDF, JPG, PNG, WebP)', 'docs_open': 'Ouvrir', 'docs_delete': 'Supprimer', 'docs_delete_q': 'Supprimer ce document ?',
    'cancel': 'Annuler', 'docs_error': 'Erreur de stockage',
  },
  'sw': {
    'official_caf': 'RASMI · CAF', 'edit_hero': 'Hariri picha za bango kuu (msimamizi)', 'hero_sub': 'Visa & Kuingia',
    'tab_process': 'Mchakato', 'tab_docs': 'Hati', 'p_match': 'Kuhudhuria mechi', 'p_tourism': 'Utalii', 'p_business': 'Biashara', 'p_family': 'Kutembelea familia', 'p_transit': 'Kupita njiani',
    'day': 'siku', 'days': 'siku', 'v_email_req': 'Barua pepe inahitajika', 'v_email_bad': 'Barua pepe si sahihi', 'v_phone_req': 'Simu inahitajika', 'v_phone_bad': 'Namba si sahihi', 'v_msg_min': 'Angalau herufi 10',
    'proc_title': 'Mchakato wako wa visa', 'proc_sub': 'Fuatilia kila hatua hadi safari', 'proc_progress': 'Hatua {n}/{t} zimekamilika', 'proc_dest': 'Unakoenda',
    'proc_login': 'Ingia ili kusawazisha maendeleo yako kwenye vifaa vyote.', 'proc_open_site': 'Fungua tovuti rasmi', 'proc_go_docs': 'Nenda kwenye hati zangu', 'proc_done': 'Mchakato wa visa umekamilika — furahia mashindano! 🎉',
    'ps_1_t': 'Angalia ustahiki wako', 'ps_1_d': 'Tumia fomu kujua visa inayokuhusu.',
    'ps_2_t': 'Kagua pasipoti yako', 'ps_2_d': 'Halali angalau miezi 6 baada ya kurudi, ikiwa na kurasa tupu.',
    'ps_3_t': 'Andaa hati zako', 'ps_3_d': 'Nakala ya pasipoti, picha, tiketi ya mechi, malazi, cheti cha homa ya manjano.',
    'ps_4_t': 'Omba mtandaoni', 'ps_4_d': 'Kwenye tovuti rasmi ya serikali ya e-visa pekee.',
    'ps_5_t': 'Lipa ada rasmi', 'ps_5_d': 'Ada hulipwa kwenye tovuti za serikali pekee. Hatuombi malipo kamwe.',
    'ps_6_t': 'Fuatilia ombi lako', 'ps_6_d': 'Hifadhi namba ya kumbukumbu na angalia barua pepe.',
    'ps_7_t': 'Chapisha na ubebe vyote', 'ps_7_d': 'Visa, cheti cha homa ya manjano, tiketi ya mechi na bima.',
    'docs_title': 'Hati zangu', 'docs_sub': 'Zimehifadhiwa kwa faragha — wewe pekee unaweza kuzifikia', 'docs_login': 'Ingia ili kuhifadhi hati zako kwa usalama.', 'docs_add': 'Ongeza hati', 'docs_type': 'Aina ya hati',
    'dt_passport': 'Pasipoti', 'dt_photo': 'Picha', 'dt_ticket': 'Tiketi ya mechi', 'dt_vaccine': 'Homa ya manjano', 'dt_lodging': 'Malazi', 'dt_insurance': 'Bima', 'dt_other': 'Nyingine',
    'docs_empty': 'Bado hakuna hati. Ongeza pasipoti, picha na tiketi.', 'docs_uploading': 'Inapakia…', 'docs_uploaded': 'Hati imehifadhiwa', 'docs_deleted': 'Hati imefutwa',
    'docs_too_big': 'Faili ni kubwa mno (juu MB 10)', 'docs_bad_type': 'Muundo haukubaliki (PDF, JPG, PNG, WebP)', 'docs_open': 'Fungua', 'docs_delete': 'Futa', 'docs_delete_q': 'Futa hati hii?',
    'cancel': 'Ghairi', 'docs_error': 'Hitilafu ya hifadhi',
  },
  'pt': {
    'official_caf': 'OFICIAL · CAF', 'edit_hero': 'Editar as fotos do banner (admin)', 'hero_sub': 'Visto & Entrada',
    'tab_process': 'Processo', 'tab_docs': 'Documentos', 'p_match': 'Assistir a jogos', 'p_tourism': 'Turismo', 'p_business': 'Negócios', 'p_family': 'Visita familiar', 'p_transit': 'Trânsito',
    'day': 'dia', 'days': 'dias', 'v_email_req': 'Email obrigatório', 'v_email_bad': 'Email inválido', 'v_phone_req': 'Telefone obrigatório', 'v_phone_bad': 'Número inválido', 'v_msg_min': 'Mín. 10 caracteres',
    'proc_title': 'O seu processo de visto', 'proc_sub': 'Acompanhe cada etapa, da elegibilidade à partida', 'proc_progress': '{n}/{t} etapas concluídas', 'proc_dest': 'Destino',
    'proc_login': 'Inicie sessão para sincronizar o seu progresso entre dispositivos.', 'proc_open_site': 'Abrir site oficial', 'proc_go_docs': 'Ir para os meus documentos', 'proc_done': 'Processo de visto concluído — bom torneio! 🎉',
    'ps_1_t': 'Verificar a elegibilidade', 'ps_1_d': 'Use o formulário para saber que visto se aplica à sua nacionalidade.',
    'ps_2_t': 'Verificar o passaporte', 'ps_2_d': 'Válido pelo menos 6 meses após o regresso, com páginas em branco.',
    'ps_3_t': 'Preparar os documentos', 'ps_3_d': 'Digitalização do passaporte, foto, bilhete de jogo, alojamento, certificado de febre amarela.',
    'ps_4_t': 'Pedir online', 'ps_4_d': 'Apenas no site governamental oficial do e-visto.',
    'ps_5_t': 'Pagar a taxa oficial', 'ps_5_d': 'As taxas pagam-se apenas em sites governamentais. Nunca pedimos pagamento.',
    'ps_6_t': 'Acompanhar o pedido', 'ps_6_d': 'Guarde o número de referência e verifique os emails.',
    'ps_7_t': 'Imprimir e levar tudo', 'ps_7_d': 'Visto, certificado de febre amarela, bilhete de jogo e seguro.',
    'docs_title': 'Os meus documentos', 'docs_sub': 'Guardados em privado — só você tem acesso', 'docs_login': 'Inicie sessão para guardar os seus documentos com segurança.', 'docs_add': 'Adicionar documento', 'docs_type': 'Tipo de documento',
    'dt_passport': 'Passaporte', 'dt_photo': 'Foto', 'dt_ticket': 'Bilhete de jogo', 'dt_vaccine': 'Febre amarela', 'dt_lodging': 'Alojamento', 'dt_insurance': 'Seguro', 'dt_other': 'Outro',
    'docs_empty': 'Sem documentos. Adicione passaporte, foto e bilhetes.', 'docs_uploading': 'A enviar…', 'docs_uploaded': 'Documento guardado', 'docs_deleted': 'Documento eliminado',
    'docs_too_big': 'Ficheiro demasiado grande (máx. 10 MB)', 'docs_bad_type': 'Formato não suportado (PDF, JPG, PNG, WebP)', 'docs_open': 'Abrir', 'docs_delete': 'Eliminar', 'docs_delete_q': 'Eliminar este documento?',
    'cancel': 'Cancelar', 'docs_error': 'Erro de armazenamento',
  },
  'ar': {
    'official_caf': 'رسمي · CAF', 'edit_hero': 'تعديل صور البانر (مسؤول)', 'hero_sub': 'التأشيرة والدخول',
    'tab_process': 'المسار', 'tab_docs': 'المستندات', 'p_match': 'حضور مباراة', 'p_tourism': 'سياحة', 'p_business': 'أعمال', 'p_family': 'زيارة عائلية', 'p_transit': 'عبور',
    'day': 'يوم', 'days': 'أيام', 'v_email_req': 'البريد مطلوب', 'v_email_bad': 'بريد غير صالح', 'v_phone_req': 'الهاتف مطلوب', 'v_phone_bad': 'رقم غير صالح', 'v_msg_min': '10 أحرف على الأقل',
    'proc_title': 'مسار تأشيرتك', 'proc_sub': 'تابع كل خطوة من الأهلية حتى المغادرة', 'proc_progress': 'اكتملت {n}/{t} خطوات', 'proc_dest': 'الوجهة',
    'proc_login': 'سجّل الدخول لمزامنة تقدمك بين الأجهزة.', 'proc_open_site': 'فتح الموقع الرسمي', 'proc_go_docs': 'الذهاب إلى مستنداتي', 'proc_done': 'اكتمل مسار التأشيرة — بطولة ممتعة! 🎉',
    'ps_1_t': 'تحقق من أهليتك', 'ps_1_d': 'استخدم النموذج لمعرفة التأشيرة المناسبة لجنسيتك.',
    'ps_2_t': 'افحص جواز سفرك', 'ps_2_d': 'صالح 6 أشهر على الأقل بعد العودة مع صفحات فارغة.',
    'ps_3_t': 'جهّز مستنداتك', 'ps_3_d': 'نسخة الجواز، صورة، تذكرة المباراة، الإقامة، شهادة الحمى الصفراء.',
    'ps_4_t': 'قدّم الطلب عبر الإنترنت', 'ps_4_d': 'فقط عبر موقع التأشيرة الإلكترونية الحكومي الرسمي.',
    'ps_5_t': 'ادفع الرسوم الرسمية', 'ps_5_d': 'تُدفع الرسوم على المواقع الحكومية فقط. لا نطلب أي دفع.',
    'ps_6_t': 'تابع طلبك', 'ps_6_d': 'احتفظ برقم المرجع وراقب بريدك الإلكتروني.',
    'ps_7_t': 'اطبع واحمل كل شيء', 'ps_7_d': 'التأشيرة، شهادة الحمى الصفراء، تذكرة المباراة والتأمين.',
    'docs_title': 'مستنداتي', 'docs_sub': 'محفوظة بشكل خاص — أنت وحدك من يصل إليها', 'docs_login': 'سجّل الدخول لحفظ مستنداتك بأمان.', 'docs_add': 'إضافة مستند', 'docs_type': 'نوع المستند',
    'dt_passport': 'جواز السفر', 'dt_photo': 'صورة', 'dt_ticket': 'تذكرة المباراة', 'dt_vaccine': 'الحمى الصفراء', 'dt_lodging': 'الإقامة', 'dt_insurance': 'التأمين', 'dt_other': 'أخرى',
    'docs_empty': 'لا توجد مستندات. أضف جواز السفر والصورة والتذاكر.', 'docs_uploading': 'جاري الرفع…', 'docs_uploaded': 'تم حفظ المستند', 'docs_deleted': 'تم حذف المستند',
    'docs_too_big': 'الملف كبير جدًا (الحد 10 م.ب)', 'docs_bad_type': 'صيغة غير مدعومة (PDF, JPG, PNG, WebP)', 'docs_open': 'فتح', 'docs_delete': 'حذف', 'docs_delete_q': 'حذف هذا المستند؟',
    'cancel': 'إلغاء', 'docs_error': 'خطأ في التخزين',
  },
};

/// Modes de visa, coûts, documents/étapes/avertissements, visa commun, vérification web, vols.
const AfcStrings _visaStrings3 = {
  'en': {
    'mode_free': 'Visa-free', 'mode_arrival': 'On arrival', 'mode_online': 'Online (e-visa / eTA)', 'mode_embassy': 'Embassy',
    'alt_options': 'Other options', 'free': 'Free', 'instant': 'Instant',
    'total_est': 'Estimated official fees if you visit all 3 hosts: ≈ {a} USD', 'low_conf': 'Indicative — confirm on the official site', 'admin_rule': 'Rule set by admin',
    'verifying': 'Verifying with official web sources (Tavily + AI)… results may update in a few seconds.',
    'verified_badge': 'Verified on web sources · {d}', 'unverified_badge': 'Indicative · could not be verified online', 'sources': 'Sources', 'ai_note': 'Analysis',
    'cv_title': 'Common CAN 2027 visa', 'cv_none': 'No official common visa for CAN 2027 announced yet. Watch CAF and the host governments. Meanwhile, see the East Africa Tourist Visa (KE + UG + RW).', 'cv_countries': 'Valid for', 'go_flights': 'Search flights',
    'dc_passport': 'Passport valid 6 months after return (2 blank pages)', 'dc_return': 'Return or onward ticket', 'dc_lodging': 'Accommodation booking', 'dc_match': 'CAN 2027 match ticket',
    'dc_funds': 'Proof of funds', 'dc_photo': 'Digital passport-style photo', 'dc_yellow': 'Yellow fever vaccination certificate', 'dc_form': 'Completed visa application form', 'dc_fee_receipt': 'Fee payment receipt',
    'st_free_1': 'Present your valid passport at the border.', 'st_free_2': 'Keep return ticket, accommodation and match ticket at hand.',
    'st_arr_1': 'Prepare the fee in USD (recent notes) or by card.', 'st_arr_2': 'Fill in the arrival form at the airport.', 'st_arr_3': 'Present passport, return ticket and accommodation.',
    'st_on_1': 'Create an account on the official portal ({site}).', 'st_on_2': 'Upload passport, photo and itinerary.', 'st_on_3': 'Pay the official fee online.', 'st_on_4': 'Print the approval and carry it with you.',
    'st_emb_1': 'Contact the embassy/consulate of {dest} in your country of residence.', 'st_emb_2': 'Book an appointment and submit the full file.', 'st_emb_3': 'Pay the consular fee and wait for processing.', 'st_emb_4': 'Collect the visa and check the dates before booking flights.',
    'w_indicative': 'Indicative information: always confirm on the official site before travelling.', 'w_yellow_all': 'Uganda: yellow fever certificate required on entry.',
    'w_yellow_cond': 'Yellow fever: required if you arrive from or transit a risk country; recommended anyway.', 'w_eta_before': 'Kenya: the eTA must be obtained BEFORE departure (no visa on arrival). Apply 7 days ahead.',
    'w_ug_no_voa': 'Uganda: visa on arrival is not guaranteed — get the e-visa before leaving.', 'w_restricted': 'Nationality subject to enhanced checks: apply via embassy, long delays. Start early.',
    'w_africa_kenya': 'Kenya: eTA exemption for African nationals announced in 2025 — confirm before departure.', 'w_cd_confirm': 'DRC: regional (EAC) exemptions keep evolving — confirm with the country\'s immigration service.',
    'w_eac_free': 'EAC citizens enter without a visa with a valid passport.',
    'w_stay': 'Requested stay ({n} d) exceeds the maximum allowed ({max} d).', 'w_official_only': 'Pay only on official government sites. Beware of intermediaries.',
    'tab_flights': 'Flights', 'fl_title': 'Flights to CAN 2027', 'fl_can_dates': 'CAN 2027: 19 June – 17 July 2027 (to be confirmed by CAF). Book early: prices rise close to the tournament.',
    'fl_origin': 'Departure airport (IATA code)', 'fl_origin_hint': 'e.g. FIH, FBM, CDG', 'fl_origin_bad': 'Enter a 3-letter IATA code (e.g. FIH).', 'fl_dest': 'Destination', 'fl_dates': 'Travel dates', 'fl_round': 'Round trip',
    'fl_search': 'Search flights', 'fl_searching': 'Searching…', 'fl_live': 'Offers found', 'fl_cheapest': 'Lowest prices by date', 'fl_no_result': 'No live offers found for these dates.',
    'fl_not_configured': 'Live prices unavailable (server keys not set): showing an estimate and comparison links.', 'fl_compare': 'Compare on', 'fl_direct': 'Direct', 'fl_stops': '{n} stop(s)', 'fl_open': 'View offer',
    'fl_estimate': 'Estimated price', 'fl_est_round': 'round trip, economy', 'fl_est_oneway': 'one way, economy',
    'fl_est_ai': 'Estimated from recent prices found online', 'fl_est_local': 'Rough estimate for your region while live prices load',
    'fl_book_check': 'Check my booking', 'fl_book_sub': 'Open the airline website with your booking reference (PNR) and surname.', 'fl_prices_note': 'Indicative prices, subject to change. Booking is done on the airline or comparison site.', 'fl_error': 'Search error',
  },
  'fr': {
    'mode_free': 'Sans visa', 'mode_arrival': "À l'arrivée", 'mode_online': 'En ligne (e-visa / eTA)', 'mode_embassy': 'Ambassade',
    'alt_options': 'Autres options', 'free': 'Gratuit', 'instant': 'Immédiat',
    'total_est': 'Frais officiels estimés si vous visitez les 3 pays hôtes : ≈ {a} USD', 'low_conf': 'Indicatif — confirmez sur le site officiel', 'admin_rule': 'Règle définie par l\'admin',
    'verifying': 'Vérification sur les sources web officielles (Tavily + IA)… le résultat peut se mettre à jour dans quelques secondes.',
    'verified_badge': 'Vérifié sur des sources web · {d}', 'unverified_badge': 'Indicatif · non vérifié en ligne', 'sources': 'Sources', 'ai_note': 'Analyse',
    'cv_title': 'Visa commun CAN 2027', 'cv_none': "Aucun visa commun officiel pour la CAN 2027 n'est annoncé pour l'instant. Suivez la CAF et les gouvernements hôtes. En attendant, voyez le East Africa Tourist Visa (KE + UG + RW).", 'cv_countries': 'Valable pour', 'go_flights': 'Chercher des vols',
    'dc_passport': "Passeport valide 6 mois après le retour (2 pages vierges)", 'dc_return': 'Billet retour ou de continuation', 'dc_lodging': "Réservation d'hébergement", 'dc_match': 'Billet de match CAN 2027',
    'dc_funds': 'Preuve de moyens financiers', 'dc_photo': "Photo d'identité numérique", 'dc_yellow': 'Certificat de vaccination fièvre jaune', 'dc_form': 'Formulaire de demande de visa complété', 'dc_fee_receipt': 'Reçu de paiement des frais',
    'st_free_1': 'Présentez votre passeport valide à la frontière.', 'st_free_2': 'Gardez billet retour, hébergement et billet de match à portée.',
    'st_arr_1': 'Préparez les frais en USD (billets récents) ou par carte.', 'st_arr_2': "Remplissez le formulaire d'arrivée à l'aéroport.", 'st_arr_3': 'Présentez passeport, billet retour et hébergement.',
    'st_on_1': 'Créez un compte sur le portail officiel ({site}).', 'st_on_2': 'Téléversez passeport, photo et itinéraire.', 'st_on_3': 'Payez les frais officiels en ligne.', 'st_on_4': "Imprimez l'autorisation et gardez-la avec vous.",
    'st_emb_1': "Contactez l'ambassade/consulat de {dest} dans votre pays de résidence.", 'st_emb_2': 'Prenez rendez-vous et déposez le dossier complet.', 'st_emb_3': 'Payez les frais consulaires et attendez le traitement.', 'st_emb_4': 'Récupérez le visa et vérifiez les dates avant de réserver vos vols.',
    'w_indicative': 'Informations indicatives : confirmez toujours sur le site officiel avant de voyager.', 'w_yellow_all': "Ouganda : certificat de fièvre jaune exigé à l'entrée.",
    'w_yellow_cond': 'Fièvre jaune : exigée si vous venez ou transitez par un pays à risque ; recommandée dans tous les cas.', 'w_eta_before': "Kenya : l'eTA doit être obtenue AVANT le départ (pas de visa à l'arrivée). Demandez-la 7 jours avant.",
    'w_ug_no_voa': "Ouganda : visa à l'arrivée non garanti — obtenez l'e-visa avant de partir.", 'w_restricted': 'Nationalité soumise à vérification renforcée : demande via ambassade, délais longs. Commencez tôt.',
    'w_africa_kenya': "Kenya : exemption d'eTA des ressortissants africains annoncée en 2025 — confirmez avant le départ.", 'w_cd_confirm': "RDC : les exemptions régionales (EAC) évoluent — confirmez auprès de l'immigration du pays.",
    'w_eac_free': "Citoyens de l'EAC : entrée sans visa avec un passeport valide.",
    'w_stay': 'Séjour demandé ({n} j) supérieur au maximum autorisé ({max} j).', 'w_official_only': 'Ne payez que sur les sites gouvernementaux officiels. Méfiez-vous des intermédiaires.',
    'tab_flights': 'Vols', 'fl_title': "Billets d'avion pour la CAN 2027", 'fl_can_dates': "CAN 2027 : 19 juin – 17 juillet 2027 (à confirmer par la CAF). Réservez tôt : les prix montent à l'approche du tournoi.",
    'fl_origin': 'Aéroport de départ (code IATA)', 'fl_origin_hint': 'Ex. FIH, FBM, CDG', 'fl_origin_bad': 'Entrez un code IATA à 3 lettres (ex. FIH).', 'fl_dest': 'Destination', 'fl_dates': 'Dates du voyage', 'fl_round': 'Aller-retour',
    'fl_search': 'Rechercher les vols', 'fl_searching': 'Recherche…', 'fl_live': 'Offres trouvées', 'fl_cheapest': 'Prix les plus bas par date', 'fl_no_result': 'Aucune offre en direct pour ces dates.',
    'fl_not_configured': 'Prix en direct indisponibles (clés serveur non configurées) : estimation et comparateurs ci-dessous.', 'fl_compare': 'Comparer sur', 'fl_direct': 'Direct', 'fl_stops': '{n} escale(s)', 'fl_open': "Voir l'offre",
    'fl_estimate': 'Prix estimé', 'fl_est_round': 'aller-retour, éco', 'fl_est_oneway': 'aller simple, éco',
    'fl_est_ai': 'Estimé à partir de prix récents trouvés en ligne', 'fl_est_local': 'Estimation approximative pour votre région pendant le chargement des prix réels',
    'fl_book_check': 'Vérifier ma réservation', 'fl_book_sub': 'Ouvrez le site de la compagnie avec votre code de réservation (PNR) et votre nom.', 'fl_prices_note': 'Prix indicatifs, susceptibles de changer. La réservation se fait sur le site de la compagnie ou du comparateur.', 'fl_error': 'Erreur de recherche',
  },
  'sw': {
    'mode_free': 'Bila visa', 'mode_arrival': 'Uwanjani', 'mode_online': 'Mtandaoni (e-visa / eTA)', 'mode_embassy': 'Ubalozi',
    'alt_options': 'Chaguo nyingine', 'free': 'Bure', 'instant': 'Papo hapo',
    'total_est': 'Ada rasmi zinazokadiriwa ukitembelea nchi zote 3: ≈ {a} USD', 'low_conf': 'Kielelezo — thibitisha kwenye tovuti rasmi', 'admin_rule': 'Kanuni ya msimamizi',
    'verifying': 'Inakagua kwenye vyanzo rasmi vya mtandaoni (Tavily + AI)…',
    'verified_badge': 'Imethibitishwa mtandaoni · {d}', 'unverified_badge': 'Kielelezo · haijathibitishwa mtandaoni', 'sources': 'Vyanzo', 'ai_note': 'Uchambuzi',
    'cv_title': 'Visa ya pamoja ya CAN 2027', 'cv_none': 'Bado hakuna visa rasmi ya pamoja ya CAN 2027. Fuata CAF na serikali mwenyeji. Kwa sasa angalia East Africa Tourist Visa (KE + UG + RW).', 'cv_countries': 'Inatumika', 'go_flights': 'Tafuta safari za ndege',
    'dc_passport': 'Pasipoti halali miezi 6 baada ya kurudi (kurasa 2 tupu)', 'dc_return': 'Tiketi ya kurudi', 'dc_lodging': 'Uhifadhi wa malazi', 'dc_match': 'Tiketi ya mechi ya CAN 2027',
    'dc_funds': 'Uthibitisho wa fedha', 'dc_photo': 'Picha ya kidijitali', 'dc_yellow': 'Cheti cha chanjo ya homa ya manjano', 'dc_form': 'Fomu ya maombi ya visa', 'dc_fee_receipt': 'Risiti ya malipo',
    'st_free_1': 'Onyesha pasipoti halali mpakani.', 'st_free_2': 'Weka tiketi ya kurudi, malazi na tiketi ya mechi karibu.',
    'st_arr_1': 'Andaa ada kwa USD (noti mpya) au kadi.', 'st_arr_2': 'Jaza fomu ya kuwasili uwanjani.', 'st_arr_3': 'Onyesha pasipoti, tiketi ya kurudi na malazi.',
    'st_on_1': 'Fungua akaunti kwenye tovuti rasmi ({site}).', 'st_on_2': 'Pakia pasipoti, picha na ratiba.', 'st_on_3': 'Lipa ada rasmi mtandaoni.', 'st_on_4': 'Chapisha idhini na ubebe nawe.',
    'st_emb_1': 'Wasiliana na ubalozi wa {dest} katika nchi unayoishi.', 'st_emb_2': 'Panga miadi na wasilisha nyaraka zote.', 'st_emb_3': 'Lipa ada ya ubalozi na usubiri.', 'st_emb_4': 'Chukua visa na angalia tarehe kabla ya kukata tiketi.',
    'w_indicative': 'Taarifa za kielelezo: thibitisha kwenye tovuti rasmi kabla ya safari.', 'w_yellow_all': 'Uganda: cheti cha homa ya manjano kinahitajika.',
    'w_yellow_cond': 'Homa ya manjano: inahitajika ukitoka nchi hatarishi; inapendekezwa kila wakati.', 'w_eta_before': 'Kenya: eTA lazima ipatikane KABLA ya safari. Omba siku 7 mapema.',
    'w_ug_no_voa': 'Uganda: visa uwanjani haihakikishwi — pata e-visa kabla.', 'w_restricted': 'Uraia unaokaguliwa zaidi: omba kupitia ubalozi, inachukua muda. Anza mapema.',
    'w_africa_kenya': 'Kenya: msamaha wa eTA kwa Waafrika ulitangazwa 2025 — thibitisha.', 'w_cd_confirm': 'DRC: misamaha ya kikanda (EAC) hubadilika — thibitisha na uhamiaji.',
    'w_eac_free': 'Raia wa EAC huingia bila visa wakiwa na pasipoti halali.',
    'w_stay': 'Muda ulioomba (siku {n}) unazidi upeo (siku {max}).', 'w_official_only': 'Lipa kwenye tovuti rasmi za serikali pekee. Jihadhari na madalali.',
    'tab_flights': 'Ndege', 'fl_title': 'Tiketi za ndege kwa CAN 2027', 'fl_can_dates': 'CAN 2027: 19 Juni – 17 Julai 2027 (CAF itathibitisha). Weka nafasi mapema.',
    'fl_origin': 'Uwanja wa kuondokea (msimbo wa IATA)', 'fl_origin_hint': 'Mf. FIH, CDG', 'fl_origin_bad': 'Weka msimbo wa IATA wa herufi 3.', 'fl_dest': 'Unakoenda', 'fl_dates': 'Tarehe za safari', 'fl_round': 'Kwenda na kurudi',
    'fl_search': 'Tafuta safari', 'fl_searching': 'Inatafuta…', 'fl_live': 'Ofa zilizopatikana', 'fl_cheapest': 'Bei za chini kwa tarehe', 'fl_no_result': 'Hakuna ofa za moja kwa moja kwa tarehe hizi.',
    'fl_not_configured': 'Bei za moja kwa moja hazipatikani (funguo za seva hazijawekwa): makadirio na viungo vya ulinganisho vinaonyeshwa.', 'fl_compare': 'Linganisha kwenye', 'fl_direct': 'Moja kwa moja', 'fl_stops': 'Vituo {n}', 'fl_open': 'Tazama ofa',
    'fl_estimate': 'Bei inayokadiriwa', 'fl_est_round': 'kwenda na kurudi, uchumi', 'fl_est_oneway': 'kwenda tu, uchumi',
    'fl_est_ai': 'Imekadiriwa kutoka bei za hivi karibuni mtandaoni', 'fl_est_local': 'Makadirio ya jumla kwa eneo lako wakati bei halisi zinapakia',
    'fl_book_check': 'Kagua uhifadhi wangu', 'fl_book_sub': 'Fungua tovuti ya shirika kwa msimbo wa uhifadhi (PNR) na jina lako.', 'fl_prices_note': 'Bei ni za kielelezo na zinaweza kubadilika.', 'fl_error': 'Hitilafu ya utafutaji',
  },
  'pt': {
    'mode_free': 'Sem visto', 'mode_arrival': 'À chegada', 'mode_online': 'Online (e-visto / eTA)', 'mode_embassy': 'Embaixada',
    'alt_options': 'Outras opções', 'free': 'Grátis', 'instant': 'Imediato',
    'total_est': 'Taxas oficiais estimadas se visitar os 3 países: ≈ {a} USD', 'low_conf': 'Indicativo — confirme no site oficial', 'admin_rule': 'Regra definida pelo admin',
    'verifying': 'A verificar em fontes web oficiais (Tavily + IA)…',
    'verified_badge': 'Verificado em fontes web · {d}', 'unverified_badge': 'Indicativo · não verificado online', 'sources': 'Fontes', 'ai_note': 'Análise',
    'cv_title': 'Visto comum CAN 2027', 'cv_none': 'Ainda não há visto comum oficial para a CAN 2027. Acompanhe a CAF e os governos anfitriões. Entretanto, veja o East Africa Tourist Visa (KE + UG + RW).', 'cv_countries': 'Válido para', 'go_flights': 'Procurar voos',
    'dc_passport': 'Passaporte válido 6 meses após o regresso (2 páginas em branco)', 'dc_return': 'Bilhete de regresso ou continuação', 'dc_lodging': 'Reserva de alojamento', 'dc_match': 'Bilhete de jogo CAN 2027',
    'dc_funds': 'Prova de meios financeiros', 'dc_photo': 'Foto digital tipo passe', 'dc_yellow': 'Certificado de vacinação febre amarela', 'dc_form': 'Formulário de pedido de visto', 'dc_fee_receipt': 'Recibo de pagamento',
    'st_free_1': 'Apresente o passaporte válido na fronteira.', 'st_free_2': 'Tenha à mão bilhete de regresso, alojamento e bilhete de jogo.',
    'st_arr_1': 'Prepare a taxa em USD (notas recentes) ou cartão.', 'st_arr_2': 'Preencha o formulário de chegada no aeroporto.', 'st_arr_3': 'Apresente passaporte, bilhete de regresso e alojamento.',
    'st_on_1': 'Crie uma conta no portal oficial ({site}).', 'st_on_2': 'Carregue passaporte, foto e itinerário.', 'st_on_3': 'Pague a taxa oficial online.', 'st_on_4': 'Imprima a autorização e leve-a consigo.',
    'st_emb_1': 'Contacte a embaixada/consulado de {dest} no seu país de residência.', 'st_emb_2': 'Marque e entregue o processo completo.', 'st_emb_3': 'Pague a taxa consular e aguarde.', 'st_emb_4': 'Levante o visto e confirme as datas antes de reservar voos.',
    'w_indicative': 'Informação indicativa: confirme sempre no site oficial antes de viajar.', 'w_yellow_all': 'Uganda: certificado de febre amarela exigido à entrada.',
    'w_yellow_cond': 'Febre amarela: exigida se vier de país de risco; recomendada sempre.', 'w_eta_before': 'Quénia: o eTA deve ser obtido ANTES da partida. Peça 7 dias antes.',
    'w_ug_no_voa': 'Uganda: visto à chegada não garantido — obtenha o e-visto antes.', 'w_restricted': 'Nacionalidade com verificação reforçada: pedido via embaixada, prazos longos.',
    'w_africa_kenya': 'Quénia: isenção de eTA para africanos anunciada em 2025 — confirme.', 'w_cd_confirm': 'RDC: as isenções regionais (EAC) evoluem — confirme com a imigração.',
    'w_eac_free': 'Cidadãos da EAC entram sem visto com passaporte válido.',
    'w_stay': 'Estadia pedida ({n} d) superior ao máximo ({max} d).', 'w_official_only': 'Pague apenas em sites oficiais do governo. Cuidado com intermediários.',
    'tab_flights': 'Voos', 'fl_title': 'Voos para a CAN 2027', 'fl_can_dates': 'CAN 2027: 19 junho – 17 julho 2027 (a confirmar pela CAF). Reserve cedo.',
    'fl_origin': 'Aeroporto de partida (código IATA)', 'fl_origin_hint': 'Ex. FIH, LIS', 'fl_origin_bad': 'Indique um código IATA de 3 letras.', 'fl_dest': 'Destino', 'fl_dates': 'Datas da viagem', 'fl_round': 'Ida e volta',
    'fl_search': 'Procurar voos', 'fl_searching': 'A procurar…', 'fl_live': 'Ofertas encontradas', 'fl_cheapest': 'Preços mais baixos por data', 'fl_no_result': 'Sem ofertas em direto para estas datas.',
    'fl_not_configured': 'Preços em direto indisponíveis (chaves do servidor não definidas): estimativa e comparadores abaixo.', 'fl_compare': 'Comparar em', 'fl_direct': 'Direto', 'fl_stops': '{n} escala(s)', 'fl_open': 'Ver oferta',
    'fl_estimate': 'Preço estimado', 'fl_est_round': 'ida e volta, económica', 'fl_est_oneway': 'só ida, económica',
    'fl_est_ai': 'Estimado a partir de preços recentes online', 'fl_est_local': 'Estimativa aproximada para a sua região enquanto carregam os preços reais',
    'fl_book_check': 'Verificar a minha reserva', 'fl_book_sub': 'Abra o site da companhia com o código de reserva (PNR) e apelido.', 'fl_prices_note': 'Preços indicativos, sujeitos a alteração.', 'fl_error': 'Erro de pesquisa',
  },
  'ar': {
    'mode_free': 'بدون تأشيرة', 'mode_arrival': 'عند الوصول', 'mode_online': 'عبر الإنترنت (e-visa / eTA)', 'mode_embassy': 'السفارة',
    'alt_options': 'خيارات أخرى', 'free': 'مجاني', 'instant': 'فوري',
    'total_est': 'الرسوم الرسمية التقديرية لزيارة الدول الثلاث: ≈ {a} دولار', 'low_conf': 'إرشادي — تأكد من الموقع الرسمي', 'admin_rule': 'قاعدة من المسؤول',
    'verifying': 'جاري التحقق من مصادر الويب الرسمية (Tavily + الذكاء الاصطناعي)…',
    'verified_badge': 'تم التحقق من مصادر الويب · {d}', 'unverified_badge': 'إرشادي · لم يُتحقق منه عبر الإنترنت', 'sources': 'المصادر', 'ai_note': 'التحليل',
    'cv_title': 'التأشيرة المشتركة لكأس إفريقيا 2027', 'cv_none': 'لم تُعلن بعد تأشيرة مشتركة رسمية. تابع الكاف والحكومات المضيفة. حاليًا انظر تأشيرة شرق أفريقيا السياحية (KE + UG + RW).', 'cv_countries': 'صالحة لـ', 'go_flights': 'ابحث عن رحلات',
    'dc_passport': 'جواز صالح 6 أشهر بعد العودة (صفحتان فارغتان)', 'dc_return': 'تذكرة العودة', 'dc_lodging': 'حجز الإقامة', 'dc_match': 'تذكرة مباراة CAN 2027',
    'dc_funds': 'إثبات الموارد المالية', 'dc_photo': 'صورة رقمية', 'dc_yellow': 'شهادة لقاح الحمى الصفراء', 'dc_form': 'استمارة طلب التأشيرة', 'dc_fee_receipt': 'إيصال دفع الرسوم',
    'st_free_1': 'قدّم جواز سفرك الساري عند الحدود.', 'st_free_2': 'احتفظ بتذكرة العودة والإقامة وتذكرة المباراة.',
    'st_arr_1': 'جهّز الرسوم بالدولار (أوراق حديثة) أو بطاقة.', 'st_arr_2': 'املأ استمارة الوصول في المطار.', 'st_arr_3': 'قدّم الجواز وتذكرة العودة والإقامة.',
    'st_on_1': 'أنشئ حسابًا على البوابة الرسمية ({site}).', 'st_on_2': 'ارفع الجواز والصورة وخط الرحلة.', 'st_on_3': 'ادفع الرسوم الرسمية عبر الإنترنت.', 'st_on_4': 'اطبع الموافقة واحملها معك.',
    'st_emb_1': 'تواصل مع سفارة/قنصلية {dest} في بلد إقامتك.', 'st_emb_2': 'احجز موعدًا وقدّم الملف كاملًا.', 'st_emb_3': 'ادفع الرسوم القنصلية وانتظر.', 'st_emb_4': 'استلم التأشيرة وتحقق من التواريخ قبل حجز الطيران.',
    'w_indicative': 'معلومات إرشادية: تأكد دائمًا من الموقع الرسمي قبل السفر.', 'w_yellow_all': 'أوغندا: شهادة الحمى الصفراء مطلوبة عند الدخول.',
    'w_yellow_cond': 'الحمى الصفراء: مطلوبة إذا كنت قادمًا من بلد معرّض للخطر؛ موصى بها دائمًا.', 'w_eta_before': 'كينيا: يجب الحصول على eTA قبل المغادرة. قدّم قبل 7 أيام.',
    'w_ug_no_voa': 'أوغندا: التأشيرة عند الوصول غير مضمونة — احصل على e-visa قبل السفر.', 'w_restricted': 'جنسية خاضعة لتدقيق إضافي: التقديم عبر السفارة ومدة طويلة.',
    'w_africa_kenya': 'كينيا: أُعلن إعفاء الأفارقة من eTA عام 2025 — تأكد.', 'w_cd_confirm': 'الكونغو الديمقراطية: إعفاءات EAC تتغير — تأكد من إدارة الهجرة.',
    'w_eac_free': 'مواطنو مجموعة شرق أفريقيا (EAC) يدخلون بدون تأشيرة بجواز سفر ساري.',
    'w_stay': 'مدة الإقامة المطلوبة ({n} يوم) تتجاوز الحد ({max} يوم).', 'w_official_only': 'ادفع فقط على المواقع الحكومية الرسمية. احذر الوسطاء.',
    'tab_flights': 'الرحلات', 'fl_title': 'رحلات إلى كأس إفريقيا 2027', 'fl_can_dates': 'كأس إفريقيا 2027: 19 يونيو – 17 يوليو 2027 (بانتظار تأكيد الكاف). احجز مبكرًا.',
    'fl_origin': 'مطار المغادرة (رمز IATA)', 'fl_origin_hint': 'مثال: FIH, CDG', 'fl_origin_bad': 'أدخل رمز IATA من 3 أحرف.', 'fl_dest': 'الوجهة', 'fl_dates': 'تواريخ السفر', 'fl_round': 'ذهاب وعودة',
    'fl_search': 'ابحث عن رحلات', 'fl_searching': 'جاري البحث…', 'fl_live': 'العروض المتاحة', 'fl_cheapest': 'أقل الأسعار حسب التاريخ', 'fl_no_result': 'لا توجد عروض مباشرة لهذه التواريخ.',
    'fl_not_configured': 'الأسعار المباشرة غير متاحة (مفاتيح الخادم غير مضبوطة): تقدير وروابط مقارنة أدناه.', 'fl_compare': 'قارن على', 'fl_direct': 'مباشر', 'fl_stops': '{n} توقف', 'fl_open': 'عرض العرض',
    'fl_estimate': 'السعر التقديري', 'fl_est_round': 'ذهاب وعودة، اقتصادية', 'fl_est_oneway': 'ذهاب فقط، اقتصادية',
    'fl_est_ai': 'تقدير من أسعار حديثة على الإنترنت', 'fl_est_local': 'تقدير تقريبي لمنطقتك أثناء تحميل الأسعار الفعلية',
    'fl_book_check': 'تحقق من حجزي', 'fl_book_sub': 'افتح موقع شركة الطيران برمز الحجز (PNR) واسمك.', 'fl_prices_note': 'أسعار إرشادية قابلة للتغيير.', 'fl_error': 'خطأ في البحث',
  },
};

final AfcStrings _visa = {
  for (final c in ['en', 'fr', 'sw', 'pt', 'ar']) c: {..._visaStrings[c]!, ..._visaStrings2[c]!, ..._visaStrings3[c]!},
};

extension _VisaStr on AfcLang {
  String v(String key, {Map<String, String> a = const {}}) => tr(_visa, key, args: a);
}

/// Code de langue courant (en/fr/sw/pt/ar), déduit des traductions chargées.
String _langCode(AfcLang l) {
  final probe = l.v('tab_form');
  for (final e in _visa.entries) {
    if (e.value['tab_form'] == probe) return e.key;
  }
  return 'en';
}

String _hostOf(String url) {
  final h = Uri.tryParse(url)?.host ?? url;
  return h.replaceFirst('www.', '');
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧭 PROVIDERS
// ═══════════════════════════════════════════════════════════════════════════

final userRoleProvider = StateProvider<String>((ref) => 'user');

final visaServiceProvider = Provider<VisaEligibilityService>((ref) {
  final svc = VisaEligibilityService(supabase: Supabase.instance.client);
  ref.onDispose(svc.dispose);
  return svc;
});

final flightServiceProvider = Provider<FlightSearchService>((ref) => FlightSearchService(supabase: Supabase.instance.client));

// ═══════════════════════════════════════════════════════════════════════════
// 📄 PAGE
// ═══════════════════════════════════════════════════════════════════════════

class VisaEligibilityPage extends ConsumerStatefulWidget {
  const VisaEligibilityPage({super.key});

  @override
  ConsumerState<VisaEligibilityPage> createState() => _VisaEligibilityPageState();
}

class _VisaEligibilityPageState extends ConsumerState<VisaEligibilityPage> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _flightsKey = GlobalKey<_FlightsTabState>();
  late final TabController _tabCtrl = TabController(length: 6, vsync: this)..addListener(_onTab);
  final AfconHeroController _hero = AfconHeroController();

  CountryInfo? _nationality = CountryInfo.byIso2('FR');
  CountryInfo? _residence = CountryInfo.byIso2('FR');
  String _purpose = 'Match attendance'; // valeur envoyée au service (anglais)
  int _stayDays = 21;
  bool _hasPassport = true;
  bool _loading = false;
  bool _verifying = false;
  String? _error;
  VisaReport? _result;
  CanCommonVisa _common = const CanCommonVisa();

  @override
  void initState() {
    super.initState();
    unawaited(_hero.loadSettings());
    unawaited(_hero.refreshAdmin());
    unawaited(_loadCommon());
  }

  Future<void> _loadCommon() async {
    final c = await ref.read(visaServiceProvider).loadCommonVisa();
    if (mounted) setState(() => _common = c);
  }

  void _onTab() {
    if (mounted && !_tabCtrl.indexIsChanging) setState(() {});
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _hero.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final l = AfcLang.of(context);
    if (!_formKey.currentState!.validate()) return;
    if (_nationality == null || _residence == null) {
      setState(() => _error = l.v('error_nationality'));
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
      _verifying = false;
    });
    HapticFeedback.mediumImpact();
    final svc = ref.read(visaServiceProvider);

    // 1) Résultat local immédiat
    final VisaReport local;
    try {
      local = await svc.check(nationality: _nationality!.iso2, residence: _residence!.iso2, purpose: _purpose, stayDays: _stayDays, hasPassport: _hasPassport);
      if (!mounted) return;
      setState(() {
        _result = local;
        _loading = false;
        _verifying = true;
      });
      _tabCtrl.animateTo(1);
      _flightsKey.currentState?.refresh(); // prix des vols prêts quand l'utilisateur ouvre l'onglet
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
      return;
    }

    // 2) Vérification Tavily → Mistral (le résultat se met à jour tout seul)
    final verified = await svc.verify(local, lang: _langCode(l));
    if (!mounted) return;
    setState(() {
      _result = verified;
      _verifying = false;
    });
  }

  void _openHistory() => showModalBottomSheet<void>(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => _HistorySheet(svc: ref.read(visaServiceProvider)));

  void _openAssistant() => showModalBottomSheet<void>(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => _AssistantSheet(svc: ref.read(visaServiceProvider), nationality: _nationality));

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final isAdmin = ref.watch(userRoleProvider) == 'admin';

    return Directionality(
      textDirection: l.dir,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          iconTheme: const IconThemeData(color: _text),
          flexibleSpace: afcGlassFlex(),
          title: afcBarTitle(l.v('title'), l.hostsLine),
          actions: [
            IconButton(icon: const Icon(Icons.history_rounded, color: _green), tooltip: l.v('history'), onPressed: _openHistory),
            if (isAdmin)
              IconButton(icon: const Icon(Icons.admin_panel_settings_rounded, color: _red), tooltip: l.v('admin'), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VisaAdminPage()))),
            const SizedBox(width: 4),
          ],
        ),
        body: Stack(
          children: [
            const Positioned.fill(child: AfcPageBackground()),
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                  child: AfcGlass(
                    radius: 16,
                    blur: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    tint: _red.withOpacity(0.08),
                    border: _red.withOpacity(0.35),
                    child: Text(l.v('banner'), textAlign: TextAlign.center, style: const TextStyle(color: _red, fontSize: 11.5, fontWeight: FontWeight.w800)),
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  child: _tabCtrl.index == 0
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                          child: AnimatedBuilder(
                            animation: _hero,
                            builder: (_, __) => AfcHeroBanner(
                              hero: _hero,
                              title: l.v('hero_sub'),
                              subtitle: l.v('title'),
                              defaultSubtitles: l.hosts,
                              badge: l.v('official_caf'),
                              editLabel: l.v('edit_hero'),
                              onEdit: () => AfconHeroAdminSheet.show(context, _hero),
                              height: 140,
                            ),
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
                TabBar(
                  controller: _tabCtrl,
                  isScrollable: true,
                  labelColor: _green,
                  unselectedLabelColor: _faint,
                  indicatorColor: _green,
                  indicatorWeight: 3,
                  dividerColor: _line,
                  labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                  tabs: [
                    Tab(text: l.v('tab_form'), icon: const Icon(Icons.edit_note_rounded, size: 20)),
                    Tab(text: l.v('tab_results'), icon: const Icon(Icons.check_circle_rounded, size: 20)),
                    Tab(text: l.v('tab_process'), icon: const Icon(Icons.timeline_rounded, size: 20)),
                    Tab(text: l.v('tab_docs'), icon: const Icon(Icons.folder_special_rounded, size: 20)),
                    Tab(text: l.v('tab_flights'), icon: const Icon(Icons.flight_takeoff_rounded, size: 20)),
                    Tab(text: l.v('tab_guides'), icon: const Icon(Icons.menu_book_rounded, size: 20)),
                  ],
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
                        onHasPassport: (val) => setState(() => _hasPassport = val),
                        onSubmit: _submit,
                      ),
                      _ResultsTab(result: _result, error: _error, common: _common, verifying: _verifying, onGoFlights: () => _tabCtrl.animateTo(4)),
                      _ProcessTab(onGoDocs: () => _tabCtrl.animateTo(3)),
                      const _DocsTab(),
                      _FlightsTab(key: _flightsKey, nationality: _nationality, residence: _residence),
                      _GuidesTab(common: _common),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openAssistant,
          backgroundColor: _green,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.support_agent_rounded),
          label: Text(l.v('assistant'), style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📝 ONGLET FORMULAIRE
// ═══════════════════════════════════════════════════════════════════════════

InputDecoration _fieldDeco() {
  return InputDecoration(
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    filled: true,
    fillColor: Colors.white.withOpacity(0.9),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _line)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _line)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _green, width: 1.6)),
  );
}

class _FormTab extends StatelessWidget {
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

  const _FormTab({required this.formKey, required this.nationality, required this.residence, required this.purpose, required this.stayDays, required this.hasPassport, required this.loading, required this.error, required this.onNationality, required this.onResidence, required this.onPurpose, required this.onStayDays, required this.onHasPassport, required this.onSubmit});

  static const _purposes = {'Match attendance': 'p_match', 'Tourism': 'p_tourism', 'Business': 'p_business', 'Family visit': 'p_family', 'Transit': 'p_transit'};

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 100),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AfcGlass(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SectionTitle(title: l.v('info_personal'), icon: Icons.person_rounded),
                  const SizedBox(height: 12),
                  _CountryField(label: l.v('nationality'), value: nationality, onChanged: onNationality),
                  const SizedBox(height: 12),
                  _CountryField(label: l.v('residence'), value: residence, onChanged: onResidence),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AfcGlass(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SectionTitle(title: l.v('info_travel'), icon: Icons.flight_rounded),
                  const SizedBox(height: 12),
                  Text(l.v('purpose'), style: const TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  DropdownButtonFormField<String>(
                    value: purpose,
                    isExpanded: true,
                    decoration: _fieldDeco(),
                    items: [for (final e in _purposes.entries) DropdownMenuItem(value: e.key, child: Text(l.v(e.value)))],
                    onChanged: (val) => onPurpose(val ?? 'Tourism'),
                  ),
                  const SizedBox(height: 12),
                  _StaySlider(value: stayDays, onChanged: onStayDays),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.v('passport'), style: const TextStyle(color: _text, fontSize: 14, fontWeight: FontWeight.w700)),
                    subtitle: Text(l.v('passport_sub'), style: const TextStyle(color: _faint, fontSize: 11)),
                    value: hasPassport,
                    activeColor: _green,
                    onChanged: onHasPassport,
                  ),
                ],
              ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: AfcGlass(
                  blur: 0,
                  radius: 14,
                  padding: const EdgeInsets.all(12),
                  tint: _red.withOpacity(0.08),
                  border: _red.withOpacity(0.3),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, color: _red, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(error!, style: const TextStyle(color: _red, fontSize: 12))),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 18),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: loading ? null : onSubmit,
                icon: loading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.search_rounded),
                label: Text(loading ? l.v('checking') : l.v('check')),
                style: FilledButton.styleFrom(backgroundColor: _green, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionTitle({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: _green.withOpacity(0.12), shape: BoxShape.circle), child: Icon(icon, color: _green, size: 15)),
        const SizedBox(width: 8),
        Expanded(child: Text(title, style: const TextStyle(color: _text, fontSize: 14, fontWeight: FontWeight.w900))),
      ],
    );
  }
}

class _CountryField extends StatelessWidget {
  final String label;
  final CountryInfo? value;
  final ValueChanged<CountryInfo?> onChanged;
  const _CountryField({required this.label, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        InkWell(
          onTap: () async {
            final picked = await showModalBottomSheet<CountryInfo>(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => CountryPickerSheet(current: value));
            if (picked != null) onChanged(picked);
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), borderRadius: BorderRadius.circular(14), border: Border.all(color: _line)),
            child: Row(
              children: [
                Text(value?.flag ?? '🌍', style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(child: Text(value?.nameFr ?? l.v('select_country'), style: TextStyle(color: value == null ? _faint : _text, fontSize: 14, fontWeight: value == null ? FontWeight.normal : FontWeight.w700))),
                const Icon(Icons.arrow_drop_down_rounded, color: _faint),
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
    _ctrl.addListener(() => setState(() => _results = CountryInfo.search(_ctrl.text)));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final total = CountryInfo.all.length;
    final count = _results.length;
    return AfcSheetShell(
      heightFactor: 0.78,
      child: Column(
        children: [
          const AfcSheetHandle(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _ctrl,
              autofocus: true,
              decoration: InputDecoration(hintText: l.v('search_country'), hintStyle: const TextStyle(color: _faint, fontSize: 12.5), prefixIcon: const Icon(Icons.search_rounded, color: _green), filled: true, fillColor: _green.withOpacity(0.06), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                Text(l.v('countries_count', a: {'n': '$total'}), style: const TextStyle(color: _faint, fontSize: 11)),
                const Spacer(),
                Text(l.v('results_count', a: {'n': '$count', 's': count > 1 ? 's' : ''}), style: const TextStyle(color: _green, fontSize: 11, fontWeight: FontWeight.w800)),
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
                  title: Text(c.nameFr, style: TextStyle(fontWeight: selected ? FontWeight.w900 : FontWeight.w600, color: selected ? _green : _text)),
                  subtitle: Text('${c.iso2} · ${c.iso3} · ${c.region}', style: const TextStyle(color: _faint, fontSize: 11)),
                  trailing: selected ? const Icon(Icons.check_circle_rounded, color: _green, size: 18) : null,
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
  final int value;
  final ValueChanged<int> onChanged;
  const _StaySlider({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(l.v('stay_days'), style: const TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w800)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: _green.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
              child: Text('$value ${value > 1 ? l.v('days') : l.v('day')}', style: const TextStyle(color: _green, fontSize: 13, fontWeight: FontWeight.w900)),
            ),
          ],
        ),
        Slider(value: value.toDouble(), min: 1, max: 90, divisions: 89, activeColor: _green, inactiveColor: _green.withOpacity(0.2), onChanged: (val) => onChanged(val.round())),
        Wrap(
          spacing: 6,
          children: [
            for (final d in [7, 14, 21, 30, 90])
              ActionChip(
                label: Text('$d', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: value == d ? Colors.white : _green)),
                backgroundColor: value == d ? _green : _green.withOpacity(0.08),
                side: BorderSide.none,
                onPressed: () => onChanged(d),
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
  final VisaReport? result;
  final String? error;
  final CanCommonVisa common;
  final bool verifying;
  final VoidCallback onGoFlights;
  const _ResultsTab({this.result, this.error, required this.common, required this.onGoFlights, this.verifying = false});

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    if (error != null && result == null) {
      return _CenterNote(icon: Icons.error_outline_rounded, color: _red, text: error!);
    }
    if (result == null) {
      return _CenterNote(icon: Icons.travel_explore_rounded, color: _faint, text: l.v('empty_results'));
    }
    final r = result!;
    final counts = <VisaMode, int>{};
    for (final x in r.results) {
      counts[x.mode] = (counts[x.mode] ?? 0) + 1;
    }
    final lowConf = r.results.any((x) => x.confidence < 0.8 && !x.fromOverride && !x.verified);
    final total = r.totalMin == r.totalMax ? r.totalMax.toStringAsFixed(0) : '${r.totalMin.toStringAsFixed(0)}–${r.totalMax.toStringAsFixed(0)}';

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 100),
      children: [
        if (verifying)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AfcGlass(
              blur: 0,
              radius: 14,
              padding: const EdgeInsets.all(12),
              tint: _blue.withOpacity(0.08),
              border: _blue.withOpacity(0.35),
              child: Row(
                children: [
                  const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: _blue)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l.v('verifying'), style: const TextStyle(color: _text, fontSize: 11.5, height: 1.35, fontWeight: FontWeight.w600))),
                ],
              ),
            ),
          ),
        AfcGlass(
          gradient: LinearGradient(colors: [_green.withOpacity(0.12), _lime.withOpacity(0.10)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [const Icon(Icons.summarize_rounded, color: _green, size: 20), const SizedBox(width: 8), Text(l.v('summary'), style: const TextStyle(color: _green, fontSize: 12, fontWeight: FontWeight.w900))]),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [for (final e in counts.entries) _Tag(text: '${e.key.emoji} ${e.value} · ${l.v(e.key.labelKey)}', color: _modeColor(e.key))]),
              const SizedBox(height: 10),
              Text(l.v('total_est', a: {'a': total}), style: const TextStyle(color: _text, fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.35)),
              if (lowConf) ...[
                const SizedBox(height: 6),
                Row(children: [const Icon(Icons.info_outline_rounded, color: _orange, size: 14), const SizedBox(width: 6), Expanded(child: Text(l.v('low_conf'), style: const TextStyle(color: _orange, fontSize: 11, fontWeight: FontWeight.w700)))]),
              ],
              const SizedBox(height: 6),
              Text('${l.v('verified_at')} ${_formatDate(r.verifiedAt ?? r.checkedAt)}', style: const TextStyle(color: _faint, fontSize: 10)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _CommonVisaCard(common: common),
        if (r.eatvHint)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: AfcGlass(
              blur: 0,
              radius: 16,
              padding: const EdgeInsets.all(12),
              tint: _yellow.withOpacity(0.18),
              border: _yellow,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.auto_awesome_rounded, color: _orange, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(l.v('eatv'), style: const TextStyle(color: _text, fontSize: 11, height: 1.4))),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: onGoFlights,
            icon: const Icon(Icons.flight_takeoff_rounded, size: 16),
            label: Text(l.v('go_flights')),
            style: OutlinedButton.styleFrom(foregroundColor: _green, side: const BorderSide(color: _green), padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          ),
        ),
        const SizedBox(height: 14),
        for (final country in r.results) _ResultCard(result: country, stayDays: r.stayDays, verifying: verifying),
      ],
    );
  }
}

class _CommonVisaCard extends StatelessWidget {
  final CanCommonVisa common;
  const _CommonVisaCard({required this.common});

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    if (!common.active) {
      return AfcGlass(
        blur: 0,
        radius: 16,
        padding: const EdgeInsets.all(12),
        tint: _cyan.withOpacity(0.08),
        border: _cyan.withOpacity(0.35),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.public_rounded, color: _cyan, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.v('cv_title'), style: const TextStyle(color: _text, fontSize: 12.5, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 3),
                  Text(l.v('cv_none'), style: const TextStyle(color: _muted, fontSize: 11, height: 1.4)),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return AfcGlass(
      blur: 0,
      radius: 16,
      padding: const EdgeInsets.all(12),
      tint: _green.withOpacity(0.10),
      border: _green,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [const Icon(Icons.verified_rounded, color: _green, size: 18), const SizedBox(width: 8), Expanded(child: Text(common.name.isEmpty ? l.v('cv_title') : common.name, style: const TextStyle(color: _text, fontSize: 13.5, fontWeight: FontWeight.w900)))]),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            if (common.cost.isNotEmpty) _Tag(text: common.cost, color: _green),
            if (common.countries.isNotEmpty) _Tag(text: '${l.v('cv_countries')} ${common.countries.join(' · ')}', color: _cyan),
          ]),
          if (common.note.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(common.note, style: const TextStyle(color: _text, fontSize: 11.5, height: 1.4)),
          ],
          if (common.url.isNotEmpty) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => launchUrl(Uri.parse(common.url), mode: LaunchMode.externalApplication),
              icon: const Icon(Icons.open_in_new_rounded, size: 14),
              label: Text(l.v('official_site')),
              style: OutlinedButton.styleFrom(foregroundColor: _green, side: const BorderSide(color: _green), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            ),
          ],
        ],
      ),
    );
  }
}

class _CenterNote extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  const _CenterNote({required this.icon, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 60, color: color), const SizedBox(height: 12), Text(text, textAlign: TextAlign.center, style: TextStyle(color: color, fontSize: 14))]),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final VisaRuling result;
  final int stayDays;
  final bool verifying;
  const _ResultCard({required this.result, required this.stayDays, required this.verifying});

  String _cost(AfcLang l) {
    final r = result;
    if (r.costText != null && r.costText!.isNotEmpty) return r.costText!;
    if (r.costMax == 0) return l.v('free');
    if (r.costMin == r.costMax) return '≈ ${r.costMax.toStringAsFixed(0)} USD';
    return '≈ ${r.costMin.toStringAsFixed(0)}–${r.costMax.toStringAsFixed(0)} USD';
  }

  String _delay(AfcLang l) {
    final r = result;
    if (r.delayText != null && r.delayText!.isNotEmpty) return r.delayText!;
    if (r.delayMax == 0) return l.v('instant');
    return '${r.delayMin}–${r.delayMax} ${l.v('days')}';
  }

  List<Widget> _verifyBlock(AfcLang l) {
    final r = result;
    if (r.fromOverride) return const [];
    return [
      const SizedBox(height: 8),
      if (r.verified)
        Row(children: [
          const Icon(Icons.verified_rounded, color: _green, size: 14),
          const SizedBox(width: 5),
          Expanded(child: Text(l.v('verified_badge', a: {'d': _formatDate(r.verifiedAt ?? DateTime.now())}), style: const TextStyle(color: _green, fontSize: 10.5, fontWeight: FontWeight.w800))),
        ])
      else if (!verifying)
        Row(children: [
          const Icon(Icons.info_outline_rounded, color: _orange, size: 14),
          const SizedBox(width: 5),
          Expanded(child: Text(l.v('unverified_badge'), style: const TextStyle(color: _orange, fontSize: 10.5, fontWeight: FontWeight.w800))),
        ]),
      if (r.verified && (r.aiNote ?? '').isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: _green.withOpacity(0.06), borderRadius: BorderRadius.circular(12), border: Border.all(color: _green.withOpacity(0.25))),
            child: Text('${l.v('ai_note')} : ${r.aiNote}', style: const TextStyle(color: _text, fontSize: 11, height: 1.35)),
          ),
        ),
      if (r.sources.isNotEmpty) ...[
        const SizedBox(height: 6),
        Text(l.v('sources'), style: const TextStyle(color: _muted, fontSize: 10.5, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final s in r.sources)
              ActionChip(
                avatar: const Icon(Icons.link_rounded, size: 13, color: _green),
                label: Text(_hostOf(s), style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: _text)),
                backgroundColor: _green.withOpacity(0.06),
                side: BorderSide.none,
                visualDensity: VisualDensity.compact,
                onPressed: () => launchUrl(Uri.parse(s), mode: LaunchMode.externalApplication),
              ),
          ],
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final r = result;
    final color = r.eligible ? _modeColor(r.mode) : _red;
    final dest = CountryInfo.byIso2(r.destination.iso2);
    final args = {'site': r.portalHost, 'dest': r.destination.label, 'n': '$stayDays', 'max': '${r.stayLimitDays}'};
    final docs = [for (final k in r.docKeys) l.v(k, a: args), ...r.rawDocs];
    final steps = [for (final k in r.stepKeys) l.v(k, a: args), ...r.rawSteps];
    final warns = [for (final k in r.warnKeys) l.v(k, a: args), ...r.rawWarnings];

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AfcGlass(
        padding: EdgeInsets.zero,
        border: color.withOpacity(0.4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: const BorderRadius.vertical(top: Radius.circular(21))),
              child: Row(
                children: [
                  Text(dest?.flag ?? '🌍', style: const TextStyle(fontSize: 28)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.destination.label, style: const TextStyle(color: _text, fontSize: 16, fontWeight: FontWeight.w900)),
                        Text('${r.mode.emoji} ${l.v(r.mode.labelKey)}', style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                    child: Text(r.eligible ? l.v('eligible') : l.v('not_eligible'), style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.3)),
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
                      Expanded(child: _InfoChip(label: l.v('delay'), value: _delay(l), icon: Icons.schedule_rounded)),
                      const SizedBox(width: 8),
                      Expanded(child: _InfoChip(label: l.v('cost'), value: _cost(l), icon: Icons.payments_rounded)),
                      const SizedBox(width: 8),
                      Expanded(child: _InfoChip(label: l.v('stay_max'), value: '${r.stayLimitDays} ${l.v('days')}', icon: Icons.calendar_today_rounded)),
                    ],
                  ),
                  if (r.fromOverride) ...[
                    const SizedBox(height: 8),
                    Row(children: [const Icon(Icons.verified_user_rounded, color: _green, size: 13), const SizedBox(width: 5), Text(l.v('admin_rule'), style: const TextStyle(color: _green, fontSize: 10.5, fontWeight: FontWeight.w800))]),
                  ],
                  ..._verifyBlock(l),
                  if (r.alternatives.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(l.v('alt_options'), style: const TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Wrap(spacing: 6, runSpacing: 6, children: [for (final m in r.alternatives) _Tag(text: '${m.emoji} ${l.v(m.labelKey)}', color: _modeColor(m))]),
                  ],
                  if (docs.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(l.v('docs_required'), style: const TextStyle(color: _green, fontSize: 12, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 6),
                    for (final d in docs) _bullet(d),
                  ],
                  if (steps.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(l.v('steps'), style: const TextStyle(color: _green, fontSize: 12, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 6),
                    for (var i = 0; i < steps.length; i++) _step(i + 1, steps[i]),
                  ],
                  if (warns.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(l.v('warnings'), style: const TextStyle(color: _red, fontSize: 12, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 6),
                    for (final w in warns)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.warning_amber_rounded, color: _red, size: 12), const SizedBox(width: 4), Expanded(child: Text(w, style: const TextStyle(color: _muted, fontSize: 11, height: 1.3)))]),
                      ),
                  ],
                  if (r.officialUrl.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => launchUrl(Uri.parse(r.officialUrl), mode: LaunchMode.externalApplication),
                        icon: const Icon(Icons.open_in_new_rounded, size: 14),
                        label: Text(l.v('official_site')),
                        style: OutlinedButton.styleFrom(foregroundColor: _green, side: const BorderSide(color: _green), padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bullet(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Container(margin: const EdgeInsets.only(top: 5), width: 6, height: 6, decoration: const BoxDecoration(color: _yellow, shape: BoxShape.circle)), const SizedBox(width: 8), Expanded(child: Text(text, style: const TextStyle(color: _text, fontSize: 12, height: 1.35)))]),
    );
  }

  Widget _step(int n, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: 22, height: 22, decoration: const BoxDecoration(color: _green, shape: BoxShape.circle), alignment: Alignment.center, child: Text('$n', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900))),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(color: _text, fontSize: 12, height: 1.35))),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _InfoChip({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: _green.withOpacity(0.05), borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [Icon(icon, size: 12, color: _faint), const SizedBox(width: 4), Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _faint, fontSize: 9)))]),
          const SizedBox(height: 2),
          Text(value, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _text, fontSize: 11.5, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🚀 ONGLET PROCESS — suivi en 7 étapes par pays hôte (table visa_process)
// ═══════════════════════════════════════════════════════════════════════════

class _ProcessTab extends StatefulWidget {
  final VoidCallback onGoDocs;
  const _ProcessTab({required this.onGoDocs});

  @override
  State<_ProcessTab> createState() => _ProcessTabState();
}

class _ProcessTabState extends State<_ProcessTab> with AutomaticKeepAliveClientMixin {
  static const _stepCount = 7;
  DestinationCountry _dest = DestinationCountry.values.first;
  Map<String, bool> _done = {};
  bool _loading = true;

  SupabaseClient get _db => Supabase.instance.client;
  String? get _uid => _db.auth.currentUser?.id;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = _uid;
    if (uid == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    try {
      final rows = await _db.from('visa_process').select('step_key, done').eq('user_id', uid).eq('destination', _dest.name);
      if (!mounted) return;
      setState(() {
        _done = {for (final r in rows) r['step_key'] as String: r['done'] == true};
        _loading = false;
      });
    } catch (e) {
      debugPrint('[VisaProcess] load error: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggle(String key) async {
    HapticFeedback.selectionClick();
    final next = !(_done[key] ?? false);
    setState(() => _done = {..._done, key: next});
    final uid = _uid;
    if (uid == null) return; // progression locale uniquement
    try {
      await _db.from('visa_process').upsert({'user_id': uid, 'destination': _dest.name, 'step_key': key, 'done': next, 'updated_at': DateTime.now().toUtc().toIso8601String()}, onConflict: 'user_id,destination,step_key');
    } catch (e) {
      debugPrint('[VisaProcess] save error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l = AfcLang.of(context);
    final doneCount = [for (var i = 1; i <= _stepCount; i++) if (_done['s$i'] == true) i].length;
    final progress = doneCount / _stepCount;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 100),
      children: [
        AfcGlass(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.v('proc_title'), style: const TextStyle(color: _text, fontSize: 15, fontWeight: FontWeight.w900)),
              const SizedBox(height: 2),
              Text(l.v('proc_sub'), style: const TextStyle(color: _faint, fontSize: 11)),
              const SizedBox(height: 12),
              Text(l.v('proc_dest'), style: const TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (final d in DestinationCountry.values)
                    ChoiceChip(
                      label: Text('${d.flag} ${d.label}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _dest == d ? Colors.white : _text)),
                      selected: _dest == d,
                      selectedColor: _green,
                      backgroundColor: _green.withOpacity(0.06),
                      side: BorderSide.none,
                      showCheckmark: false,
                      onSelected: (_) {
                        setState(() {
                          _dest = d;
                          _done = {};
                        });
                        _load();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: progress, minHeight: 9, backgroundColor: _green.withOpacity(0.12), valueColor: const AlwaysStoppedAnimation(_green)))),
                  const SizedBox(width: 10),
                  Text(l.v('proc_progress', a: {'n': '$doneCount', 't': '$_stepCount'}), style: const TextStyle(color: _green, fontSize: 11, fontWeight: FontWeight.w800)),
                ],
              ),
              if (_uid == null) ...[
                const SizedBox(height: 10),
                Row(children: [const Icon(Icons.cloud_off_rounded, color: _orange, size: 14), const SizedBox(width: 6), Expanded(child: Text(l.v('proc_login'), style: const TextStyle(color: _orange, fontSize: 10.5, fontWeight: FontWeight.w700)))]),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_loading)
          const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(color: _green)))
        else ...[
          for (var i = 1; i <= _stepCount; i++) _stepCard(l, i),
          if (doneCount == _stepCount)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: AfcGlass(blur: 0, tint: _lime.withOpacity(0.16), border: _lime, child: Text(l.v('proc_done'), textAlign: TextAlign.center, style: const TextStyle(color: AfcColors.greenDeep, fontSize: 13, fontWeight: FontWeight.w900))),
            ),
        ],
      ],
    );
  }

  Widget _stepCard(AfcLang l, int i) {
    final key = 's$i';
    final done = _done[key] ?? false;
    Widget? action;
    if (i == 3) {
      action = TextButton.icon(onPressed: widget.onGoDocs, icon: const Icon(Icons.folder_special_rounded, size: 15), label: Text(l.v('proc_go_docs')), style: TextButton.styleFrom(foregroundColor: _green, padding: EdgeInsets.zero, visualDensity: VisualDensity.compact));
    } else if (i == 4 || i == 5) {
      action = TextButton.icon(onPressed: () => launchUrl(Uri.parse(_dest.officialUrl), mode: LaunchMode.externalApplication), icon: const Icon(Icons.open_in_new_rounded, size: 15), label: Text(l.v('proc_open_site')), style: TextButton.styleFrom(foregroundColor: _green, padding: EdgeInsets.zero, visualDensity: VisualDensity.compact));
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AfcGlass(
        radius: 18,
        blur: 0,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
        border: done ? _green.withOpacity(0.5) : AfcColors.glassBorder,
        tint: done ? _green.withOpacity(0.07) : AfcColors.glass,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => _toggle(key),
              child: Container(
                width: 30,
                height: 30,
                margin: const EdgeInsetsDirectional.only(end: 10, top: 2),
                decoration: BoxDecoration(shape: BoxShape.circle, color: done ? _green : Colors.white, border: Border.all(color: done ? _green : _line, width: 1.6)),
                alignment: Alignment.center,
                child: done ? const Icon(Icons.check_rounded, color: Colors.white, size: 18) : Text('$i', style: const TextStyle(color: _green, fontWeight: FontWeight.w900, fontSize: 13)),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.v('ps_${i}_t'), style: TextStyle(color: _text, fontSize: 13, fontWeight: FontWeight.w900, decoration: done ? TextDecoration.lineThrough : null)),
                  const SizedBox(height: 2),
                  Text(l.v('ps_${i}_d'), style: const TextStyle(color: _muted, fontSize: 11, height: 1.35)),
                  if (action != null) action,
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
// 🗂️ ONGLET DOCUMENTS — stockage privé (Supabase Storage, bucket visa_documents)
// ═══════════════════════════════════════════════════════════════════════════

class _StoredDoc {
  final String name;
  final String type;
  final String label;
  final int? size;
  final DateTime date;
  const _StoredDoc({required this.name, required this.type, required this.label, required this.size, required this.date});
}

class _DocsTab extends StatefulWidget {
  const _DocsTab();

  @override
  State<_DocsTab> createState() => _DocsTabState();
}

class _DocsTabState extends State<_DocsTab> with AutomaticKeepAliveClientMixin {
  static const _bucket = 'visa_documents';
  static const _maxBytes = 10 * 1024 * 1024;
  static const _exts = ['pdf', 'jpg', 'jpeg', 'png', 'webp'];
  static const _types = <String, (String, IconData, Color)>{
    'passport': ('dt_passport', Icons.badge_rounded, _green),
    'photo': ('dt_photo', Icons.portrait_rounded, _cyan),
    'ticket': ('dt_ticket', Icons.confirmation_number_rounded, _red),
    'vaccine': ('dt_vaccine', Icons.vaccines_rounded, _orange),
    'lodging': ('dt_lodging', Icons.hotel_rounded, _lime),
    'insurance': ('dt_insurance', Icons.shield_rounded, AfcColors.greenDeep),
    'other': ('dt_other', Icons.description_rounded, _muted),
  };

  String _type = 'passport';
  List<_StoredDoc> _docs = [];
  bool _loading = true;
  bool _uploading = false;

  SupabaseClient get _db => Supabase.instance.client;
  String? get _uid => _db.auth.currentUser?.id;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = _uid;
    if (uid == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    try {
      final files = await _db.storage.from(_bucket).list(path: uid);
      final docs = <_StoredDoc>[];
      for (final f in files) {
        final parts = f.name.split('__'); // type__timestamp__nom.ext
        if (parts.length < 3) continue;
        final ts = int.tryParse(parts[1]) ?? 0;
        final size = f.metadata?['size'];
        docs.add(_StoredDoc(name: f.name, type: parts[0], label: parts.sublist(2).join('__'), size: size is num ? size.toInt() : null, date: DateTime.fromMillisecondsSinceEpoch(ts)));
      }
      docs.sort((a, b) => b.date.compareTo(a.date));
      if (!mounted) return;
      setState(() {
        _docs = docs;
        _loading = false;
      });
    } catch (e) {
      debugPrint('[VisaDocs] list error: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toast(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)), backgroundColor: error ? _red : _green, behavior: SnackBarBehavior.floating));
  }

  String _safeName(String name) {
    final s = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return s.length > 60 ? s.substring(s.length - 60) : s;
  }

  Future<void> _pickAndUpload() async {
    final l = AfcLang.of(context);
    final uid = _uid;
    if (uid == null || _uploading) return;
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: _exts, withData: true);
      if (result == null || result.files.isEmpty) return;
      final f = result.files.first;
      final ext = (f.extension ?? '').toLowerCase();
      if (!_exts.contains(ext)) return _toast(l.v('docs_bad_type'), error: true);
      final bytes = f.bytes ?? (f.path != null ? await File(f.path!).readAsBytes() : null);
      if (bytes == null) return _toast(l.v('docs_error'), error: true);
      if (bytes.length > _maxBytes) return _toast(l.v('docs_too_big'), error: true);

      setState(() => _uploading = true);
      final path = '$uid/${_type}__${DateTime.now().millisecondsSinceEpoch}__${_safeName(f.name)}';
      final contentType = ext == 'pdf' ? 'application/pdf' : (ext == 'png' ? 'image/png' : (ext == 'webp' ? 'image/webp' : 'image/jpeg'));
      await _db.storage.from(_bucket).uploadBinary(path, bytes, fileOptions: FileOptions(contentType: contentType));
      if (!mounted) return;
      _toast(l.v('docs_uploaded'));
      await _load();
    } catch (e) {
      debugPrint('[VisaDocs] upload error: $e');
      if (mounted) _toast('${l.v('docs_error')} : $e', error: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _open(_StoredDoc d) async {
    final uid = _uid;
    if (uid == null) return;
    try {
      final url = await _db.storage.from(_bucket).createSignedUrl('$uid/${d.name}', 300);
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) _toast('${AfcLang.of(context).v('docs_error')} : $e', error: true);
    }
  }

  Future<void> _delete(_StoredDoc d) async {
    final l = AfcLang.of(context);
    final uid = _uid;
    if (uid == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(l.v('docs_delete_q'), style: const TextStyle(color: _text, fontWeight: FontWeight.w900, fontSize: 15)),
        content: Text(d.label, style: const TextStyle(color: _muted, fontSize: 12)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.v('cancel'), style: const TextStyle(color: _muted))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), style: FilledButton.styleFrom(backgroundColor: _red), child: Text(l.v('docs_delete'))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _db.storage.from(_bucket).remove(['$uid/${d.name}']);
      if (!mounted) return;
      _toast(l.v('docs_deleted'));
      await _load();
    } catch (e) {
      if (mounted) _toast('${l.v('docs_error')} : $e', error: true);
    }
  }

  String _size(int? b) {
    if (b == null) return '';
    return b < 1024 * 1024 ? '${(b / 1024).toStringAsFixed(0)} Ko' : '${(b / (1024 * 1024)).toStringAsFixed(1)} Mo';
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l = AfcLang.of(context);
    final loggedIn = _uid != null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 100),
      children: [
        AfcGlass(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: _green.withOpacity(0.12), shape: BoxShape.circle), child: const Icon(Icons.lock_rounded, color: _green, size: 18)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.v('docs_title'), style: const TextStyle(color: _text, fontSize: 15, fontWeight: FontWeight.w900)),
                        Text(l.v('docs_sub'), style: const TextStyle(color: _faint, fontSize: 10.5)),
                      ],
                    ),
                  ),
                ],
              ),
              if (!loggedIn) ...[
                const SizedBox(height: 12),
                Row(children: [const Icon(Icons.login_rounded, color: _orange, size: 16), const SizedBox(width: 8), Expanded(child: Text(l.v('docs_login'), style: const TextStyle(color: _orange, fontSize: 12, fontWeight: FontWeight.w700)))]),
              ] else ...[
                const SizedBox(height: 14),
                Text(l.v('docs_type'), style: const TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final e in _types.entries)
                      ChoiceChip(
                        avatar: Icon(e.value.$2, size: 15, color: _type == e.key ? Colors.white : e.value.$3),
                        label: Text(l.v(e.value.$1), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _type == e.key ? Colors.white : _text)),
                        selected: _type == e.key,
                        selectedColor: e.value.$3,
                        backgroundColor: e.value.$3.withOpacity(0.08),
                        side: BorderSide.none,
                        showCheckmark: false,
                        onSelected: (_) => setState(() => _type = e.key),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: _uploading ? null : _pickAndUpload,
                    icon: _uploading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.upload_file_rounded),
                    label: Text(_uploading ? l.v('docs_uploading') : l.v('docs_add')),
                    style: FilledButton.styleFrom(backgroundColor: _green, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), textStyle: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (loggedIn && _loading)
          const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(color: _green)))
        else if (loggedIn && _docs.isEmpty)
          Padding(padding: const EdgeInsets.all(24), child: Text(l.v('docs_empty'), textAlign: TextAlign.center, style: const TextStyle(color: _faint, fontSize: 12.5)))
        else
          for (final d in _docs) _docTile(l, d),
      ],
    );
  }

  Widget _docTile(AfcLang l, _StoredDoc d) {
    final meta = _types[d.type] ?? _types['other']!;
    final subtitle = [l.v(meta.$1), _size(d.size), l.date('dd MMM yyyy', d.date)].where((s) => s.isNotEmpty).join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AfcGlass(
        radius: 18,
        blur: 0,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(width: 40, height: 40, decoration: BoxDecoration(shape: BoxShape.circle, color: meta.$3.withOpacity(0.14), border: Border.all(color: meta.$3.withOpacity(0.3))), child: Icon(meta.$2, color: meta.$3, size: 20)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _text, fontSize: 12.5, fontWeight: FontWeight.w800)),
                  Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _faint, fontSize: 10.5)),
                ],
              ),
            ),
            IconButton(tooltip: l.v('docs_open'), icon: const Icon(Icons.open_in_new_rounded, color: _green, size: 20), onPressed: () => _open(d)),
            IconButton(tooltip: l.v('docs_delete'), icon: const Icon(Icons.delete_outline_rounded, color: _red, size: 20), onPressed: () => _delete(d)),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ✈️ ONGLET VOLS — prix affichés directement (estimation instantanée +
//    recherche automatique + offres live + prix par date + comparateurs)
// ═══════════════════════════════════════════════════════════════════════════

class _FlightsTab extends ConsumerStatefulWidget {
  final CountryInfo? nationality;
  final CountryInfo? residence;
  const _FlightsTab({super.key, required this.nationality, required this.residence});

  @override
  ConsumerState<_FlightsTab> createState() => _FlightsTabState();
}

class _FlightsTabState extends ConsumerState<_FlightsTab> with AutomaticKeepAliveClientMixin {
  final _originCtrl = TextEditingController();
  bool _originEdited = false;
  String _dest = 'NBO';
  DateTime _depart = FlightSearchService.canDepart;
  DateTime _return = FlightSearchService.canReturn;
  bool _round = true;
  bool _loading = false;
  String? _error;
  int _seq = 0;
  Timer? _debounce;
  late FlightBundle _bundle;

  @override
  bool get wantKeepAlive => true;

  String? get _resIso => widget.residence?.iso2 ?? widget.nationality?.iso2;
  String get _defaultOrigin => FlightSearchService.originFor(_resIso);

  @override
  void initState() {
    super.initState();
    _originCtrl.text = _defaultOrigin;
    // Prix visible IMMÉDIATEMENT (estimation locale), puis remplacé par les vrais prix.
    _bundle = FlightBundle(configured: false, live: const [], cheapest: const [], estimate: FlightSearchService.localEstimate(_resIso, round: _round));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _search(auto: true);
    });
  }

  @override
  void didUpdateWidget(covariant _FlightsTab old) {
    super.didUpdateWidget(old);
    final changed = old.residence?.iso2 != widget.residence?.iso2 || old.nationality?.iso2 != widget.nationality?.iso2;
    if (!changed) return;
    if (!_originEdited && _originCtrl.text != _defaultOrigin) _originCtrl.text = _defaultOrigin;
    _scheduleSearch();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _originCtrl.dispose();
    super.dispose();
  }

  /// Appelée par la page après un résultat visa : relance la recherche de prix.
  Future<void> refresh() => _search(auto: true);

  void _scheduleSearch() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), () {
      if (mounted) _search(auto: true);
    });
  }

  bool get _originValid => RegExp(r'^[A-Za-z]{3}$').hasMatch(_originCtrl.text.trim());

  String _d(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final last = DateTime(2027, 12, 31);
    if (_round) {
      final start = _depart.isBefore(today) ? today : _depart;
      final end = _return.isBefore(start) ? start.add(const Duration(days: 7)) : _return;
      final picked = await showDateRangePicker(
        context: context,
        firstDate: today,
        lastDate: last,
        initialDateRange: DateTimeRange(start: start, end: end.isAfter(last) ? last : end),
        builder: (ctx, child) => Theme(data: Theme.of(ctx).copyWith(colorScheme: Theme.of(ctx).colorScheme.copyWith(primary: _green)), child: child!),
      );
      if (picked != null) {
        setState(() {
          _depart = picked.start;
          _return = picked.end;
        });
        _search(auto: true);
      }
    } else {
      final picked = await showDatePicker(
        context: context,
        firstDate: today,
        lastDate: last,
        initialDate: _depart.isBefore(today) ? today : _depart,
        builder: (ctx, child) => Theme(data: Theme.of(ctx).copyWith(colorScheme: Theme.of(ctx).colorScheme.copyWith(primary: _green)), child: child!),
      );
      if (picked != null) {
        setState(() => _depart = picked);
        _search(auto: true);
      }
    }
  }

  Future<void> _search({bool auto = false}) async {
    if (!mounted) return;
    final l = AfcLang.of(context);
    final seq = ++_seq;
    final local = FlightSearchService.localEstimate(_resIso, round: _round);

    if (!_originValid) {
      setState(() {
        _bundle = FlightBundle(configured: false, live: const [], cheapest: const [], estimate: local);
        _loading = false;
        _error = auto ? null : l.v('fl_origin_bad');
      });
      return;
    }

    if (!auto) {
      FocusScope.of(context).unfocus();
      HapticFeedback.mediumImpact();
    }
    setState(() {
      _loading = true;
      _error = null;
    });

    final b = await ref.read(flightServiceProvider).searchAll(
          origin: _originCtrl.text.trim(),
          destination: _dest,
          depart: _depart,
          ret: _round ? _return : null,
          lang: _langCode(l),
        );
    if (!mounted || seq != _seq) return;
    setState(() {
      _bundle = FlightBundle(configured: b.configured, live: b.live, cheapest: b.cheapest, estimate: b.estimate ?? local, error: b.error);
      _loading = false;
    });
  }

  String _dur(int min) => min <= 0 ? '' : '${min ~/ 60}h${(min % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l = AfcLang.of(context);
    final svc = ref.read(flightServiceProvider);
    final b = _bundle;
    final links = _originValid ? svc.deepLinks(origin: _originCtrl.text.trim(), destination: _dest, depart: _depart, ret: _round ? _return : null) : <String, String>{};
    final noLive = b.live.isEmpty && b.cheapest.isEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 100),
      children: [
        AfcGlass(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SectionTitle(title: l.v('fl_title'), icon: Icons.flight_takeoff_rounded),
              const SizedBox(height: 8),
              Text(l.v('fl_can_dates'), style: const TextStyle(color: _muted, fontSize: 11, height: 1.4)),
              const SizedBox(height: 12),
              Text(l.v('fl_origin'), style: const TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              TextField(
                controller: _originCtrl,
                textCapitalization: TextCapitalization.characters,
                maxLength: 3,
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[A-Za-z]'))],
                onChanged: (_) {
                  setState(() => _originEdited = true);
                  if (_originValid) _scheduleSearch();
                },
                decoration: _fieldDeco().copyWith(hintText: l.v('fl_origin_hint'), counterText: '', prefixIcon: const Icon(Icons.flight_land_rounded, color: _green)),
              ),
              const SizedBox(height: 12),
              Text(l.v('fl_dest'), style: const TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final e in FlightSearchService.afconAirports.entries)
                    ChoiceChip(
                      label: Text('${e.key} · ${e.value}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _dest == e.key ? Colors.white : _text)),
                      selected: _dest == e.key,
                      selectedColor: _green,
                      backgroundColor: _green.withOpacity(0.06),
                      side: BorderSide.none,
                      showCheckmark: false,
                      onSelected: (_) {
                        setState(() => _dest = e.key);
                        _search(auto: true);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.v('fl_round'), style: const TextStyle(color: _text, fontSize: 13, fontWeight: FontWeight.w700)),
                value: _round,
                activeColor: _green,
                onChanged: (v) {
                  setState(() => _round = v);
                  _search(auto: true);
                },
              ),
              Text(l.v('fl_dates'), style: const TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              InkWell(
                onTap: _pickDates,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), borderRadius: BorderRadius.circular(14), border: Border.all(color: _line)),
                  child: Row(
                    children: [
                      const Icon(Icons.date_range_rounded, color: _green, size: 20),
                      const SizedBox(width: 10),
                      Expanded(child: Text(_round ? '${_d(_depart)}  →  ${_d(_return)}' : _d(_depart), style: const TextStyle(color: _text, fontSize: 14, fontWeight: FontWeight.w700))),
                      const Icon(Icons.arrow_drop_down_rounded, color: _faint),
                    ],
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: const TextStyle(color: _red, fontSize: 12)),
              ],
              const SizedBox(height: 14),
              SizedBox(
                height: 50,
                child: FilledButton.icon(
                  onPressed: _loading ? null : () => _search(),
                  icon: _loading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.search_rounded),
                  label: Text(_loading ? l.v('fl_searching') : l.v('fl_search')),
                  style: FilledButton.styleFrom(backgroundColor: _green, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                ),
              ),
            ],
          ),
        ),
        if (b.estimate != null) ...[
          const SizedBox(height: 12),
          _estimateCard(l, b.estimate!),
        ],
        if (b.live.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(l.v('fl_live'), style: const TextStyle(color: _text, fontSize: 13, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          for (final o in b.live) _offerTile(l, o),
        ],
        if (b.cheapest.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(l.v('fl_cheapest'), style: const TextStyle(color: _text, fontSize: 13, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          for (final o in b.cheapest) _offerTile(l, o),
        ],
        if (!_loading && noLive) ...[
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline_rounded, color: _orange, size: 14),
              const SizedBox(width: 6),
              Expanded(child: Text(b.configured ? l.v('fl_no_result') : l.v('fl_not_configured'), style: const TextStyle(color: _muted, fontSize: 11, height: 1.35))),
            ],
          ),
        ],
        if (links.isNotEmpty) ...[
          const SizedBox(height: 12),
          AfcGlass(
            radius: 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.v('fl_compare'), style: const TextStyle(color: _green, fontSize: 12, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final e in links.entries)
                      OutlinedButton.icon(
                        onPressed: () => launchUrl(Uri.parse(e.value), mode: LaunchMode.externalApplication),
                        icon: const Icon(Icons.open_in_new_rounded, size: 14),
                        label: Text(e.key, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                        style: OutlinedButton.styleFrom(foregroundColor: _green, side: const BorderSide(color: _green), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        AfcGlass(
          radius: 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionTitle(title: l.v('fl_book_check'), icon: Icons.fact_check_rounded),
              const SizedBox(height: 6),
              Text(l.v('fl_book_sub'), style: const TextStyle(color: _muted, fontSize: 11, height: 1.4)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final a in FlightSearchService.airlines)
                    ActionChip(
                      avatar: const Icon(Icons.flight_rounded, size: 14, color: _green),
                      label: Text(a.$1, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _text)),
                      backgroundColor: _green.withOpacity(0.06),
                      side: BorderSide.none,
                      onPressed: () => launchUrl(Uri.parse(a.$2), mode: LaunchMode.externalApplication),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(l.v('fl_prices_note'), textAlign: TextAlign.center, style: const TextStyle(color: _faint, fontSize: 10.5, height: 1.4)),
      ],
    );
  }

  Widget _estimateCard(AfcLang l, FlightEstimate e) {
    String n(double v) => v.toStringAsFixed(0);
    return AfcGlass(
      gradient: LinearGradient(colors: [_cyan.withOpacity(0.14), _green.withOpacity(0.10)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.sell_rounded, color: _green, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text(l.v('fl_estimate'), style: const TextStyle(color: _green, fontSize: 12, fontWeight: FontWeight.w900))),
            if (_loading) const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: _green)),
          ]),
          const SizedBox(height: 6),
          Text('≈ ${n(e.min)}–${n(e.max)} ${e.currency}', style: const TextStyle(color: _text, fontSize: 22, fontWeight: FontWeight.w900)),
          Text(_round ? l.v('fl_est_round') : l.v('fl_est_oneway'), style: const TextStyle(color: _muted, fontSize: 11)),
          const SizedBox(height: 6),
          Text(e.fromAi ? l.v('fl_est_ai') : l.v('fl_est_local'), style: TextStyle(color: e.fromAi ? _green : _orange, fontSize: 10.5, fontWeight: FontWeight.w800)),
          if (e.note.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(e.note, style: const TextStyle(color: _text, fontSize: 11, height: 1.35)),
          ],
          if (e.sources.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final s in e.sources)
                  ActionChip(
                    avatar: const Icon(Icons.link_rounded, size: 13, color: _green),
                    label: Text(_hostOf(s), style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: _text)),
                    backgroundColor: _green.withOpacity(0.06),
                    side: BorderSide.none,
                    visualDensity: VisualDensity.compact,
                    onPressed: () => launchUrl(Uri.parse(s), mode: LaunchMode.externalApplication),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _offerTile(AfcLang l, FlightOffer o) {
    final stops = o.stopsOut == 0 ? l.v('fl_direct') : l.v('fl_stops', a: {'n': '${o.stopsOut}'});
    final dur = _dur(o.durationMin);
    final times = [if (o.departAt != null) _formatDate(o.departAt!), if (o.returnAt != null) '↩ ${_formatDate(o.returnAt!)}'].join('   ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AfcGlass(
        radius: 16,
        blur: 0,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(o.airlines.isEmpty ? '—' : o.airlines.join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _text, fontSize: 12.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text([stops, if (dur.isNotEmpty) dur].join(' · '), style: const TextStyle(color: _muted, fontSize: 11)),
                  if (times.isNotEmpty) Text(times, style: const TextStyle(color: _faint, fontSize: 10.5)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${o.price.toStringAsFixed(0)} ${o.currency}', style: const TextStyle(color: _green, fontSize: 15, fontWeight: FontWeight.w900)),
                if (o.link != null && o.link!.isNotEmpty)
                  TextButton(
                    onPressed: () => launchUrl(Uri.parse(o.link!), mode: LaunchMode.externalApplication),
                    style: TextButton.styleFrom(foregroundColor: _green, padding: EdgeInsets.zero, visualDensity: VisualDensity.compact, minimumSize: const Size(0, 24)),
                    child: Text(l.v('fl_open'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📚 ONGLET GUIDES
// ═══════════════════════════════════════════════════════════════════════════

class _GuidesTab extends StatelessWidget {
  final CanCommonVisa common;
  const _GuidesTab({required this.common});

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 100),
      children: [
        AfcSectionHeader(title: l.v('guides_title')),
        const SizedBox(height: 12),
        for (final dest in DestinationCountry.values) _GuideCard(flag: dest.flag, country: dest.label, capital: dest.capital, url: dest.officialUrl),
        const SizedBox(height: 14),
        AfcSectionHeader(title: l.v('common_visa')),
        const SizedBox(height: 10),
        _CommonVisaCard(common: common),
        const SizedBox(height: 10),
        AfcGlass(
          gradient: LinearGradient(colors: [_yellow.withOpacity(0.22), Colors.white.withOpacity(0.8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          border: _yellow,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [const Icon(Icons.auto_awesome_rounded, color: _orange, size: 20), const SizedBox(width: 8), Expanded(child: Text(l.v('eatv_title'), style: const TextStyle(color: _text, fontSize: 14, fontWeight: FontWeight.w900)))]),
              const SizedBox(height: 8),
              Text(l.v('eatv_desc'), style: const TextStyle(color: _text, fontSize: 12, height: 1.4)),
              const SizedBox(height: 10),
              Wrap(spacing: 6, runSpacing: 6, children: [_Tag(text: l.v('tag_100'), color: _green), _Tag(text: l.v('tag_90'), color: _cyan), _Tag(text: l.v('tag_5'), color: _orange), _Tag(text: l.v('tag_multi'), color: _lime)]),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => launchUrl(Uri.parse('https://www.eac.int/east-african-tourist-visa'), mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.open_in_new_rounded, size: 14),
                label: Text(l.v('eatv_site')),
                style: OutlinedButton.styleFrom(foregroundColor: _green, side: const BorderSide(color: _green), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AfcSectionHeader(title: l.v('reminders')),
        const SizedBox(height: 10),
        _ReminderTile(icon: Icons.vaccines_rounded, title: l.v('rem_vaccine_t'), subtitle: l.v('rem_vaccine_s'), color: _red),
        _ReminderTile(icon: Icons.health_and_safety_rounded, title: l.v('rem_malaria_t'), subtitle: l.v('rem_malaria_s'), color: _orange),
        _ReminderTile(icon: Icons.shield_rounded, title: l.v('rem_insurance_t'), subtitle: l.v('rem_insurance_s'), color: _cyan),
        _ReminderTile(icon: Icons.event_seat_rounded, title: l.v('rem_ticket_t'), subtitle: l.v('rem_ticket_s'), color: _green),
      ],
    );
  }
}

class _GuideCard extends StatelessWidget {
  final String flag;
  final String country;
  final String capital;
  final String url;
  const _GuideCard({required this.flag, required this.country, required this.capital, required this.url});

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AfcGlass(
        radius: 18,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Text(flag, style: const TextStyle(fontSize: 32)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(country, style: const TextStyle(color: _text, fontSize: 15, fontWeight: FontWeight.w900)),
                  Text('${l.v('capital')} : $capital', style: const TextStyle(color: _muted, fontSize: 11)),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
              icon: const Icon(Icons.open_in_new_rounded, size: 13),
              label: Text(l.v('official'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
              style: OutlinedButton.styleFrom(foregroundColor: _green, side: const BorderSide(color: _green), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final Color color;
  const _Tag({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(10), border: Border.all(color: color.withOpacity(0.4))),
      child: Text(text, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w900)),
    );
  }
}

class _ReminderTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  const _ReminderTile({required this.icon, required this.title, required this.subtitle, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AfcGlass(
        radius: 16,
        blur: 0,
        padding: const EdgeInsets.all(12),
        tint: color.withOpacity(0.06),
        border: color.withOpacity(0.25),
        child: Row(
          children: [
            Container(width: 40, height: 40, decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.15)), child: Icon(icon, color: color, size: 19)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: _text, fontSize: 13, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(color: _muted, fontSize: 11)),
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
// 🕓 SHEET HISTORIQUE (ASYNC depuis Supabase)
// ═══════════════════════════════════════════════════════════════════════════

class _HistorySheet extends StatefulWidget {
  final VisaEligibilityService svc;
  const _HistorySheet({required this.svc});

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
    final l = AfcLang.of(context);
    final items = _items ?? [];
    return AfcSheetShell(
      heightFactor: 0.75,
      child: Column(
        children: [
          const AfcSheetHandle(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Icon(Icons.history_rounded, color: _green, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(l.v('history_title'), style: const TextStyle(color: _text, fontSize: 14, fontWeight: FontWeight.w900))),
                IconButton(icon: const Icon(Icons.refresh_rounded, color: _muted, size: 18), onPressed: _loading ? null : _load),
                if (items.isNotEmpty)
                  TextButton(
                    onPressed: () async {
                      await widget.svc.clearHistory();
                      _load();
                    },
                    child: Text(l.v('history_clear'), style: const TextStyle(color: _red, fontSize: 12)),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: _line),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: _green))
                : _error != null
                    ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('$_error', textAlign: TextAlign.center, style: const TextStyle(color: _red))))
                    : items.isEmpty
                        ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(l.v('history_empty'), textAlign: TextAlign.center, style: const TextStyle(color: _faint, fontSize: 13))))
                        : ListView.builder(
                            itemCount: items.length,
                            itemBuilder: (context, i) {
                              final r = items[i];
                              final createdAt = r['created_at'];
                              final date = createdAt is int ? DateTime.fromMillisecondsSinceEpoch(createdAt) : (DateTime.tryParse('${createdAt ?? ''}') ?? DateTime.now());
                              final natIso = '${r['nationality'] ?? r['nationality_iso2'] ?? ''}';
                              final nat = CountryInfo.byIso2(natIso);
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                leading: CircleAvatar(backgroundColor: _green.withOpacity(0.12), child: Text(nat?.flag ?? '🌍', style: const TextStyle(fontSize: 18))),
                                title: Text('${nat?.nameFr ?? natIso} · ${r['stay_days'] ?? 0} ${l.v('days')}', style: const TextStyle(color: _text, fontSize: 13, fontWeight: FontWeight.w700)),
                                subtitle: Text(_formatDate(date), style: const TextStyle(color: _faint, fontSize: 11)),
                                trailing: const Icon(Icons.chevron_right_rounded, color: _faint, size: 18),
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
// 🤖 SHEET ASSISTANT (Supabase Edge Function + IA)
// ═══════════════════════════════════════════════════════════════════════════

class _AssistantSheet extends ConsumerStatefulWidget {
  final VisaEligibilityService svc;
  final CountryInfo? nationality;
  const _AssistantSheet({required this.svc, this.nationality});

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
    final l = AfcLang.of(context);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _sending = true);
    HapticFeedback.mediumImpact();
    try {
      await widget.svc.submitAssistanceRequest(message: _msgCtrl.text.trim(), nationality: widget.nationality?.iso2 ?? 'XX', email: _emailCtrl.text.trim(), phone: _phoneCtrl.text.trim());
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: _green, behavior: SnackBarBehavior.floating, content: Text(l.v('assistant_success'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))));
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: _red, content: Text('${l.v('assistant_error')} : $e', style: const TextStyle(color: Colors.white))));
    }
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  InputDecoration _deco(String label, IconData icon, {String? hint}) {
    return _fieldDeco().copyWith(labelText: label, hintText: hint, prefixIcon: Icon(icon, color: _green), alignLabelWithHint: true);
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    return AfcSheetShell(
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
        padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(context).viewInsets.bottom + 16),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AfcSheetHandle(),
                Row(
                  children: [
                    Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: _green.withOpacity(0.12), shape: BoxShape.circle), child: const Icon(Icons.support_agent_rounded, color: _green, size: 18)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l.v('assistant_title'), style: const TextStyle(color: _text, fontSize: 14.5, fontWeight: FontWeight.w900)),
                          Text(l.v('assistant_sub'), style: const TextStyle(color: _faint, fontSize: 11)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: () => setState(() => _faqExpanded = !_faqExpanded),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: _green.withOpacity(0.06), borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      children: [
                        const Icon(Icons.help_outline_rounded, color: _green, size: 16),
                        const SizedBox(width: 8),
                        const Expanded(child: Text('FAQ', style: TextStyle(color: _text, fontSize: 12.5, fontWeight: FontWeight.w900))),
                        Icon(_faqExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: _faint),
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
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: _line)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l.v('faq_${i}_q'), style: const TextStyle(color: _text, fontSize: 12, fontWeight: FontWeight.w900)),
                            const SizedBox(height: 4),
                            Text(l.v('faq_${i}_a'), style: const TextStyle(color: _muted, fontSize: 11, height: 1.35)),
                          ],
                        ),
                      ),
                    ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _deco(l.v('assistant_email'), Icons.email_outlined),
                  validator: (val) {
                    if (val == null || val.isEmpty) return l.v('v_email_req');
                    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(val)) return l.v('v_email_bad');
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: _deco(l.v('assistant_phone'), Icons.phone_rounded, hint: '+33 6 12 34 56 78'),
                  validator: (val) {
                    if (val == null || val.isEmpty) return l.v('v_phone_req');
                    if (val.replaceAll(RegExp(r'[^0-9]'), '').length < 8) return l.v('v_phone_bad');
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _msgCtrl,
                  maxLines: 4,
                  decoration: _deco(l.v('assistant_message'), Icons.chat_bubble_outline_rounded, hint: l.v('assistant_message_hint')),
                  validator: (val) => (val == null || val.trim().length < 10) ? l.v('v_msg_min') : null,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: _sending ? null : _send,
                    icon: _sending ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send_rounded),
                    label: Text(_sending ? l.v('assistant_sending') : l.v('assistant_send')),
                    style: FilledButton.styleFrom(backgroundColor: _green, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  ),
                ),
                const SizedBox(height: 10),
                AfcGlass(
                  blur: 0,
                  radius: 14,
                  padding: const EdgeInsets.all(10),
                  tint: _yellow.withOpacity(0.16),
                  border: _yellow,
                  child: Row(children: [const Icon(Icons.info_outline_rounded, color: _orange, size: 16), const SizedBox(width: 8), Expanded(child: Text(l.v('assistant_disclaimer'), style: const TextStyle(color: _text, fontSize: 11, height: 1.3)))]),
                ),
              ],
            ),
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
  return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}
