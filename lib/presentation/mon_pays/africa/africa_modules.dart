// lib/presentation/mon_pays/africa/africa_modules.dart
//
// AFRICA DÉCOUVERTE v5 — Modules : catalogue des services, tuiles pays,
// page de contenu générique, quiz, phrases (traducteur + leçon du jour),
// checklist de départ, itinéraire multi-pays, SOS voyageur.

import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:thix_id/core/theme/thix_design_policy.dart';
import 'africa_admin_sheet.dart';
import 'africa_core.dart';
import 'africa_widgets.dart';

// ============================================================================
// CATALOGUE DES SERVICES
// ============================================================================
enum ServiceType { content, tool, route }

class ServiceDef {
  final String key;
  final String title;
  final String tileLabel;
  final String subtitle;
  final String emoji;
  final ServiceType type;
  final List<String> kinds;
  final String? tool;
  final String? routeKey;
  const ServiceDef(
    this.key,
    this.title,
    this.tileLabel,
    this.subtitle,
    this.emoji,
    this.type, {
    this.kinds = const [],
    this.tool,
    this.routeKey,
  });
}

class ServiceGroup {
  final String title;
  final String emoji;
  final List<ServiceDef> services;
  const ServiceGroup(this.title, this.emoji, this.services);
}

const List<ServiceGroup> kServiceGroups = [
  ServiceGroup('Mobilité & voyage', '🧳', [
    ServiceDef('formalites', 'Formalités par destination', 'Formalités\n& Visas',
        'Visa, e-Visa, passeport, vaccins, délais', '🛂', ServiceType.content,
        kinds: ['visa']),
    ServiceDef('ambassades', 'Ambassades & consulats', 'Ambassades\n& Consulats',
        'Adresses, contacts, horaires', '🏢', ServiceType.content, kinds: ['embassy']),
    ServiceDef('transport', 'Transport', 'Transport\n& Vols',
        'Bus inter-villes, vols, location, transferts', '🚌', ServiceType.content,
        kinds: ['transport']),
    ServiceDef('itineraire', 'Itinéraire multi-pays', 'Itinéraire\nmulti-pays',
        'Créez un parcours, ex : RDC, Rwanda, Kenya, Tanzanie', '🧭', ServiceType.tool,
        tool: 'itinerary'),
    ServiceDef('checklist', 'Checklist de départ', 'Checklist\nde départ',
        'Documents, argent, santé, connectivité, sécurité', '✅', ServiceType.tool,
        tool: 'checklist'),
    ServiceDef('sos', 'SOS voyageur', 'SOS\nvoyageur',
        'Urgences, hôpitaux, ambassade, police, assistance', '🚨', ServiceType.tool,
        tool: 'sos'),
    ServiceDef('evenements', 'Événements à destination', 'Événements\n& Billets',
        'Festivals, matchs, concerts, conférences, foires', '🎫', ServiceType.content,
        kinds: ['event']),
  ]),
  ServiceGroup('Culture & langues', '🎭', [
    ServiceDef('traducteur', 'Traducteur & leçon du jour', 'Langues\n& Traduction',
        'Swahili, lingala, wolof, hausa, yoruba, amharique…', '🗣️', ServiceType.tool,
        tool: 'phrasebook'),
    ServiceDef('gastronomie', 'Gastronomie', 'Gastronomie\n& Recettes',
        'Plats, recettes, restaurants, ingrédients', '🍲', ServiceType.content,
        kinds: ['food']),
    ServiceDef('musique', 'Musique & cinéma', 'Musique\n& Cinéma',
        'Artistes, playlists, films, séries, FESPACO', '🎬', ServiceType.content,
        kinds: ['music']),
    ServiceDef('artisanat', 'Mode & artisanat', 'Mode\n& Artisanat',
        'Wax, créateurs, bijoux, tissus', '🧵', ServiceType.content, kinds: ['craft']),
    ServiceDef('histoire', 'Histoire interactive', 'Histoire\ninteractive',
        'Frise chronologique par pays et par période', '⏳', ServiceType.content,
        kinds: ['history', 'historical']),
    ServiceDef('quiz', 'Quiz Afrique', 'Quiz\nAfrique',
        'Capitales, drapeaux, pays : testez-vous', '🏆', ServiceType.tool, tool: 'quiz'),
  ]),
  ServiceGroup('Média & communauté', '📡', [
    ServiceDef('monafrique', 'Mon Afrique', 'Mon\nAfrique',
        'Le fil des pays et des centres d’intérêt', '🌍', ServiceType.content,
        kinds: ['moment', 'news', 'video']),
    ServiceDef('createurs', 'Créateurs par pays', 'Créateurs\n& Lives',
        'Vidéos, reportages, lives, comptes vérifiés', '📹', ServiceType.content,
        kinds: ['creator', 'video']),
    ServiceDef('podcasts', 'Radio & podcasts', 'Radio\n& Podcasts',
        'Culture, business, sport, diaspora', '🎙️', ServiceType.content, kinds: ['podcast']),
    ServiceDef('calendrier', 'Calendrier continental', 'Calendrier\ncontinental',
        'CAN, festivals, journées nationales, salons', '📅', ServiceType.content,
        kinds: ['event']),
    ServiceDef('clubs', 'Clubs diaspora', 'Clubs\nDiaspora',
        'Communautés par pays d’origine et ville', '🤝', ServiceType.content,
        kinds: ['club']),
    ServiceDef('discussions', 'Discussions modérées', 'Discussions\nmodérées',
        'Voyage, business, études, vie locale', '💬', ServiceType.route,
        routeKey: 'discussions'),
    ServiceDef('alertes', 'Alertes communautaires', 'Alertes\n& Entraide',
        'Personnes recherchées, objets perdus (THIX TRACE)', '📢', ServiceType.route,
        kinds: ['alert'], routeKey: 'thix_trace'),
  ]),
  ServiceGroup('Services THIX', '✨', [
    ServiceDef('sante', 'Santé voyage — THIX SANTE', 'Santé\nvoyage',
        'Cliniques, pharmacies, téléconsultation, carnet', '🏥', ServiceType.route,
        kinds: ['health'], routeKey: 'thix_sante'),
    ServiceDef('education', 'Éducation', 'Éducation &\nOpportunités',
        'Universités, écoles, formations, diplômes', '🎓', ServiceType.content,
        kinds: ['education']),
    ServiceDef('mariage', 'Événements & mariage — THIX MARIAGE', 'Mariage\n& Fêtes',
        'Salles, prestataires culturels par pays', '💍', ServiceType.route,
        kinds: ['wedding'], routeKey: 'thix_mariage'),
    ServiceDef('ia', 'Assistant THIX IA', 'Assistant\nTHIX IA',
        'Préparer un voyage, comparer deux pays, traduire', '🤖', ServiceType.route,
        routeKey: 'thix_ia'),
  ]),
];

ServiceDef serviceByKey(String key) {
  for (final g in kServiceGroups) {
    for (final s in g.services) {
      if (s.key == key) return s;
    }
  }
  return kServiceGroups.first.services.first;
}

void _snack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(msg),
    behavior: SnackBarBehavior.floating,
    backgroundColor: Af.navyDeep,
  ));
}

void openService(BuildContext context, ServiceDef s, {String? countryCode}) {
  HapticFeedback.lightImpact();
  switch (s.type) {
    case ServiceType.tool:
      Widget page;
      switch (s.tool) {
        case 'quiz':
          page = const QuizPage();
          break;
        case 'phrasebook':
          page = const PhrasebookPage();
          break;
        case 'checklist':
          page = const ChecklistPage();
          break;
        case 'itinerary':
          page = ItineraryPage(startCode: countryCode);
          break;
        default:
          page = AfricaListPage(
            title: 'SOS voyageur',
            kinds: const ['sos', 'embassy', 'health'],
            countryCode: countryCode,
            header: const _SosHeader(),
          );
      }
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));
      break;
    case ServiceType.route:
      final path = s.routeKey == null ? null : kAfricaRoutes[s.routeKey];
      if (path != null) {
        context.push(path);
      } else if (s.kinds.isNotEmpty) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AfricaListPage(title: s.title, kinds: s.kinds, countryCode: countryCode),
          ),
        );
      } else {
        _snack(context, '${s.title} : bientôt disponible');
      }
      break;
    case ServiceType.content:
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AfricaListPage(title: s.title, kinds: s.kinds, countryCode: countryCode),
        ),
      );
      break;
  }
}

// ============================================================================
// TUILES « EXPLOREZ LE PAYS »
// ============================================================================
class HubTile {
  final String label;
  final String emoji;
  final List<String> kinds;
  final String? drcRoute;
  const HubTile(this.label, this.emoji, this.kinds, {this.drcRoute});
}

const List<HubTile> kCountryTiles = [
  HubTile('Culture &\nTraditions', '🥁', ['culture', 'people', 'language', 'food', 'music', 'craft']),
  HubTile('Institutions &\nAutorités', '🏛️', ['authority', 'province', 'historical', 'citizen'],
      drcRoute: '/mon-pays/authorities'),
  HubTile('Économie &\nInvestissements', '📈', ['economy']),
  HubTile('Tourisme &\nDestinations', '🏜️', ['tourism', 'wonder']),
  HubTile('Actualités\nNationales', '📰', ['news'], drcRoute: '/mon-pays/news'),
  HubTile('Éducation &\nOpportunités', '🎓', ['education']),
  HubTile('Carte & Infos\nPratiques', '🗺️', ['info', 'visa', 'embassy', 'transport', 'sos'],
      drcRoute: '/mon-pays/provinces'),
  HubTile('Vidéos &\nReportages', '▶️', ['video']),
];

const List<String> kAfricaTileKeys = [
  'formalites', 'traducteur', 'gastronomie', 'histoire', 'quiz', 'podcasts', 'calendrier', 'ia',
];

void openCountryTile(BuildContext context, HubTile t, Country c) {
  HapticFeedback.lightImpact();
  if (c.code == kDrcCode && t.drcRoute != null) {
    context.push(t.drcRoute!);
    return;
  }
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => AfricaListPage(
        title: t.label.replaceAll('\n', ' '),
        kinds: t.kinds,
        countryCode: c.code,
      ),
    ),
  );
}

void openAllOfCountry(BuildContext context, Country c) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => AfricaListPage(
        title: 'Tout sur ${withArt(c)}',
        kinds: [for (final k in kKindSpecs) if (k.key != 'hero') k.key],
        countryCode: c.code,
      ),
    ),
  );
}

// ============================================================================
// TOUS LES SERVICES
// ============================================================================
class AllServicesPage extends StatelessWidget {
  final String? countryCode;
  const AllServicesPage({super.key, this.countryCode});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThixPolicy.surfaceSoft,
      appBar: AppBar(
        backgroundColor: Af.navy,
        foregroundColor: Colors.white,
        title: const Text('Services Afrique Découverte', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          for (final g in kServiceGroups) ...[
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 10),
              child: Text('${g.emoji}  ${g.title}',
                  style: ThixPolicy.titleStyle.copyWith(fontWeight: FontWeight.w900, color: Af.navy)),
            ),
            for (final s in g.services)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: ThixPolicy.card,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: ThixPolicy.shadowCard(opacity: 0.05),
                ),
                child: ListTile(
                  leading: Container(
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Af.cream,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(s.emoji, style: const TextStyle(fontSize: 24)),
                  ),
                  title: Text(s.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(s.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => openService(context, s, countryCode: countryCode),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

// ============================================================================
// PAGE DE CONTENU GÉNÉRIQUE
// ============================================================================
Future<void> _openUrl(String url) async {
  final u = Uri.tryParse(url.startsWith('http') ? url : 'https://$url');
  if (u != null && await canLaunchUrl(u)) {
    await launchUrl(u, mode: LaunchMode.externalApplication);
  }
}

Future<void> _call(String phone) async {
  final u = Uri.parse('tel:${phone.replaceAll(' ', '')}');
  if (await canLaunchUrl(u)) await launchUrl(u);
}

class AfricaListPage extends ConsumerStatefulWidget {
  final String title;
  final List<String> kinds;
  final String? countryCode;
  final Widget? header;
  const AfricaListPage({
    super.key,
    required this.title,
    required this.kinds,
    this.countryCode,
    this.header,
  });

  @override
  ConsumerState<AfricaListPage> createState() => _AfricaListPageState();
}

class _AfricaListPageState extends ConsumerState<AfricaListPage> {
  String? _country;

  @override
  void initState() {
    super.initState();
    _country = widget.countryCode;
  }

  Future<void> _pickCountry() async {
    final res = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CountryPickerSheet(selected: _country),
    );
    if (res == null) return;
    setState(() => _country = res.isEmpty ? null : res);
  }

  void _detail(AfricaItem it, Map<String, AfricaItem> profiles) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ItemDetailSheet(
        item: it,
        theme: themeFor(it.countryCode ?? _country, profiles),
        onOpenCountry: (c) => setState(() => _country = c),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = ref.watch(isAdminProvider).value ?? false;
    final all = ref.watch(africaContentProvider).valueOrNull ?? const <AfricaItem>[];
    final profiles = profilesOf(all);
    final th = themeFor(_country, profiles);
    final country = countryByCode(_country);

    final filtered = all
        .where((i) => widget.kinds.contains(i.kind) && (_country == null || i.countryCode == _country))
        .toList();

    return Scaffold(
      backgroundColor: ThixPolicy.surfaceSoft,
      appBar: AppBar(
        backgroundColor: th.primary,
        foregroundColor: Colors.white,
        title: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        actions: [
          InkWell(
            onTap: _pickCountry,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.16),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Text(country?.flag ?? '🌍', style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 5),
                  Text(country?.name ?? 'Afrique',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                  const Icon(Icons.expand_more_rounded, size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              backgroundColor: th.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Ajouter', style: TextStyle(fontWeight: FontWeight.w900)),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => AdminSheet(initialKind: widget.kinds.first, initialCountry: _country),
              ),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
        children: [
          if (widget.header != null) widget.header!,
          if (filtered.isEmpty)
            Container(
              margin: const EdgeInsets.only(top: 30),
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: ThixPolicy.card,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  const Text('🌍', style: TextStyle(fontSize: 46)),
                  const SizedBox(height: 10),
                  Text(
                    isAdmin
                        ? 'Rien de publié ici. Utilisez « Ajouter » pour publier le premier contenu.'
                        : 'Le contenu arrive bientôt${country != null ? ' pour ${withArt(country)}' : ''}.',
                    textAlign: TextAlign.center,
                    style: ThixPolicy.captionStyle.copyWith(color: ThixPolicy.textSecondary, height: 1.4),
                  ),
                ],
              ),
            )
          else
            for (final k in widget.kinds)
              ..._section(k, filtered.where((i) => i.kind == k).toList(), profiles, th),
        ],
      ),
    );
  }

  List<Widget> _section(String kind, List<AfricaItem> items, Map<String, AfricaItem> profiles, CountryTheme th) {
    if (items.isEmpty) return const [];
    final spec = kindSpec(kind);
    return [
      if (widget.kinds.length > 1)
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 10),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(color: th.accent, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(width: 8),
              Text('${spec.emoji}  ${spec.label}',
                  style: ThixPolicy.titleStyle.copyWith(fontWeight: FontWeight.w900, fontSize: 15)),
            ],
          ),
        ),
      for (var i = 0; i < items.length; i++) _tile(items[i], i, profiles),
    ];
  }

  Widget _tile(AfricaItem it, int idx, Map<String, AfricaItem> profiles) {
    final spec = kindSpec(it.kind);
    final c = countryByCode(it.countryCode);
    final img = it.thumbnailUrl;
    final has = (img ?? '').startsWith('http');
    final phone = it.meta('phone');
    final url = it.meta('url');
    final g = Af.palettes[idx % Af.palettes.length];

    return InkWell(
      onTap: () => _detail(it, profiles),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: ThixPolicy.card,
          borderRadius: BorderRadius.circular(18),
          boxShadow: ThixPolicy.shadowCard(opacity: 0.05),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 68,
                height: 68,
                child: has
                    ? CachedNetworkImage(imageUrl: img!, fit: BoxFit.cover)
                    : Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(gradient: LinearGradient(colors: g)),
                        child: Text(spec.emoji, style: const TextStyle(fontSize: 30)),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (c != null && _country == null)
                    Text('${c.flag}  ${c.name}', style: ThixPolicy.microStyle),
                  Text(
                    it.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ThixPolicy.captionStyle.copyWith(
                        fontWeight: FontWeight.w900, color: ThixPolicy.inkDeep, height: 1.2),
                  ),
                  if (it.subtitle != null)
                    Text(it.subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis, style: ThixPolicy.microStyle),
                  if (it.tag != null)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: Af.gold.withOpacity(0.25),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(it.tag!.toUpperCase(),
                          style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: Af.ink)),
                    ),
                ],
              ),
            ),
            if (phone != null)
              IconButton(
                onPressed: () => _call(phone),
                icon: const Icon(Icons.call_rounded, color: Af.green),
                tooltip: 'Appeler',
              ),
            if (url != null)
              IconButton(
                onPressed: () => _openUrl(url),
                icon: const Icon(Icons.open_in_new_rounded, color: Af.royal),
                tooltip: 'Source officielle',
              ),
            if (phone == null && url == null) const Icon(Icons.chevron_right_rounded, color: ThixPolicy.textMuted),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// SOS VOYAGEUR (en-tête)
// ============================================================================
class _SosHeader extends StatelessWidget {
  const _SosHeader();

  @override
  Widget build(BuildContext context) {
    const tips = [
      'Contactez d’abord les secours locaux du pays où vous vous trouvez.',
      'Prévenez votre ambassade ou consulat (numéros publiés ci-dessous par pays).',
      'Informez un proche de votre position et de votre état.',
      'Gardez une copie numérique de votre passeport et de votre assurance.',
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFFB91C1C), Color(0xFF7F1D1D)]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.emergency_rounded, color: Colors.white, size: 26),
              SizedBox(width: 10),
              Text('En cas d’urgence',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
            ],
          ),
          const SizedBox(height: 10),
          for (final t in tips)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•  ', style: TextStyle(color: Colors.white)),
                  Expanded(
                    child: Text(t, style: const TextStyle(color: Colors.white, fontSize: 12.5, height: 1.35)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          Text(
            'Choisissez votre pays (en haut à droite) pour voir ses numéros d’urgence, hôpitaux et ambassades.',
            style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// QUIZ AFRIQUE
// ============================================================================
class _Q {
  final String prompt;
  final String big;
  final List<String> options;
  final int answer;
  const _Q(this.prompt, this.big, this.options, this.answer);
}

class QuizPage extends StatefulWidget {
  const QuizPage({super.key});

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  final _rnd = math.Random();
  // Capitales ambiguës (plusieurs capitales ou siège contesté) exclues du quiz.
  static const _ambiguous = {'ZA', 'SZ', 'BJ', 'BI', 'CI', 'TZ'};
  late List<_Q> _qs;
  int _i = 0;
  int _score = 0;
  int _best = 0;
  int? _picked;

  @override
  void initState() {
    super.initState();
    _qs = _build();
  }

  List<_Q> _build() {
    final pool = kCountries.where((c) => !_ambiguous.contains(c.code)).toList()..shuffle(_rnd);
    final qs = <_Q>[];
    for (var i = 0; i < 10; i++) {
      final c = pool[i];
      final others = (List<Country>.from(pool)..remove(c)..shuffle(_rnd)).take(3).toList();
      final opts = [c, ...others]..shuffle(_rnd);
      final ans = opts.indexOf(c);
      switch (i % 3) {
        case 0:
          qs.add(_Q('Quelle est la capitale ${deArt(c)} ?', c.flag, opts.map((e) => e.capital).toList(), ans));
          break;
        case 1:
          qs.add(_Q('À quel pays appartient ce drapeau ?', c.flag, opts.map((e) => e.name).toList(), ans));
          break;
        default:
          qs.add(_Q('De quel pays ${c.capital} est-elle la capitale ?', '🏙️', opts.map((e) => e.name).toList(), ans));
      }
    }
    return qs;
  }

  void _restart() => setState(() {
        _qs = _build();
        _i = 0;
        _score = 0;
        _picked = null;
      });

  @override
  Widget build(BuildContext context) {
    final done = _i >= _qs.length;
    return Scaffold(
      backgroundColor: ThixPolicy.surfaceSoft,
      appBar: AppBar(
        backgroundColor: Af.navy,
        foregroundColor: Colors.white,
        title: const Text('Quiz Afrique', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text('Score : $_score', style: const TextStyle(fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
      body: done ? _result() : _question(_qs[_i]),
    );
  }

  Widget _question(_Q q) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        LinearProgressIndicator(
          value: (_i + 1) / _qs.length,
          backgroundColor: ThixPolicy.border,
          color: Af.gold,
          minHeight: 6,
          borderRadius: BorderRadius.circular(3),
        ),
        const SizedBox(height: 8),
        Text('Question ${_i + 1} / ${_qs.length}', style: ThixPolicy.microStyle),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Af.navy, Af.navyDeep]),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              Text(q.big, style: const TextStyle(fontSize: 76)),
              const SizedBox(height: 10),
              Text(q.prompt,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        const SizedBox(height: 18),
        for (var i = 0; i < q.options.length; i++) _option(q, i),
        if (_picked != null) ...[
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: () => setState(() {
              _i++;
              _picked = null;
              if (_i >= _qs.length && _score > _best) _best = _score;
            }),
            style: ElevatedButton.styleFrom(
              backgroundColor: Af.navy,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            ),
            child: Text(_i == _qs.length - 1 ? 'Voir le résultat' : 'Question suivante',
                style: const TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ],
    );
  }

  Widget _option(_Q q, int i) {
    Color bg = ThixPolicy.card;
    Color fg = ThixPolicy.inkDeep;
    if (_picked != null) {
      if (i == q.answer) {
        bg = Af.green;
        fg = Colors.white;
      } else if (i == _picked) {
        bg = Af.red;
        fg = Colors.white;
      }
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: _picked != null
            ? null
            : () {
                HapticFeedback.selectionClick();
                setState(() {
                  _picked = i;
                  if (i == q.answer) _score++;
                });
              },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ThixPolicy.border),
          ),
          child: Text(q.options[i],
              style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 15)),
        ),
      ),
    );
  }

  Widget _result() {
    final pct = _score / _qs.length;
    final msg = pct >= 0.9
        ? 'Excellent ! Vous connaissez l’Afrique sur le bout des doigts.'
        : pct >= 0.6
            ? 'Bravo ! Encore un effort pour devenir expert.'
            : 'Continuez à explorer : chaque pays a son histoire.';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🏆', style: TextStyle(fontSize: 80)),
            const SizedBox(height: 10),
            Text('$_score / ${_qs.length}',
                style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w900, color: Af.navy)),
            const SizedBox(height: 6),
            Text(msg, textAlign: TextAlign.center, style: ThixPolicy.bodyStyle.copyWith(height: 1.4)),
            const SizedBox(height: 6),
            Text('Meilleur score : $_best', style: ThixPolicy.microStyle),
            const SizedBox(height: 22),
            ElevatedButton.icon(
              onPressed: _restart,
              icon: const Icon(Icons.replay_rounded),
              label: const Text('Rejouer'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Af.gold,
                foregroundColor: Af.navyDeep,
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// LANGUES : PHRASES + LEÇON DU JOUR
// ============================================================================
class _Lang {
  final String name;
  final String flag;
  final List<List<String>> phrases; // [français, local, prononciation]
  const _Lang(this.name, this.flag, this.phrases);
}

const List<_Lang> _kLangs = [
  _Lang('Swahili', '🇹🇿', [
    ['Bonjour', 'Habari / Jambo', 'ha-ba-ri / djam-bo'],
    ['Merci', 'Asante', 'a-san-té'],
    ['Bienvenue', 'Karibu', 'ka-ri-bou'],
    ['Au revoir', 'Kwaheri', 'kwa-hé-ri'],
  ]),
  _Lang('Lingala', '🇨🇩', [
    ['Bonjour', 'Mbote', 'm-bo-té'],
    ['Merci', 'Matondi', 'ma-ton-di'],
    ['Comment ça va ?', 'Ozali malamu ?', 'o-za-li ma-la-mou'],
    ['Au revoir', 'Tokomonana', 'to-ko-mo-na-na'],
  ]),
  _Lang('Wolof', '🇸🇳', [
    ['Salutation', 'Salaam maalekum', 'sa-lam ma-lé-koum'],
    ['Comment vas-tu ?', 'Na nga def ?', 'na nga dèf'],
    ['Merci', 'Jërëjëf', 'djé-ré-djèf'],
    ['Au revoir', 'Ba beneen yoon', 'ba bé-nène yon'],
  ]),
  _Lang('Haoussa', '🇳🇪', [
    ['Bonjour', 'Sannu', 'san-nou'],
    ['Merci', 'Na gode', 'na go-dé'],
    ['Bienvenue', 'Barka da zuwa', 'bar-ka da zou-wa'],
    ['Au revoir', 'Sai an jima', 'saï an dji-ma'],
  ]),
  _Lang('Yoruba', '🇳🇬', [
    ['Bonjour (matin)', 'Ẹ kú àárọ̀', 'é kou a-a-ro'],
    ['Merci', 'Ẹ ṣé', 'é shé'],
    ['Bienvenue', 'Ẹ káàbọ̀', 'é ka-a-bo'],
    ['Au revoir', 'O dàbọ̀', 'o da-bo'],
  ]),
  _Lang('Amharique', '🇪🇹', [
    ['Bonjour', 'Selam — ሰላም', 'sé-lam'],
    ['Merci', 'Ameseginalehu — አመሰግናለሁ', 'a-mé-sé-gui-na-lé-hou'],
    ['Au revoir', 'Dehna hun — ደህና ሁን', 'dé-na houn'],
  ]),
  _Lang('Arabe', '🇪🇬', [
    ['Bonjour', 'Marhaba — مرحبا', 'mar-ha-ba'],
    ['Merci', 'Shukran — شكرا', 'chou-kran'],
    ['Bienvenue', 'Ahlan wa sahlan — أهلا وسهلا', 'ah-lan wa sah-lan'],
    ['Au revoir', 'Ma‘a salama — مع السلامة', 'ma-a sa-la-ma'],
  ]),
  _Lang('Portugais', '🇦🇴', [
    ['Bonjour', 'Olá / Bom dia', 'o-la / bon di-a'],
    ['Merci', 'Obrigado(a)', 'o-bri-ga-dou'],
    ['Bienvenue', 'Bem-vindo(a)', 'beng-vin-dou'],
    ['Au revoir', 'Adeus / Até logo', 'a-dé-ouch'],
  ]),
  _Lang('Anglais', '🇬🇭', [
    ['Bonjour', 'Hello', ''],
    ['Merci', 'Thank you', ''],
    ['Bienvenue', 'Welcome', ''],
    ['Au revoir', 'Goodbye', ''],
  ]),
];

class PhrasebookPage extends StatefulWidget {
  const PhrasebookPage({super.key});

  @override
  State<PhrasebookPage> createState() => _PhrasebookPageState();
}

class _PhrasebookPageState extends State<PhrasebookPage> {
  int _sel = 0;

  @override
  Widget build(BuildContext context) {
    final lang = _kLangs[_sel];
    final doy = DateTime.now().difference(DateTime(DateTime.now().year, 1, 1)).inDays;
    final dl = _kLangs[doy % _kLangs.length];
    final dp = dl.phrases[doy % dl.phrases.length];

    return Scaffold(
      backgroundColor: ThixPolicy.surfaceSoft,
      appBar: AppBar(
        backgroundColor: Af.navy,
        foregroundColor: Colors.white,
        title: const Text('Langues & leçon du jour', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Af.navy, Af.navyDeep]),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.wb_sunny_rounded, color: Af.gold, size: 18),
                    const SizedBox(width: 6),
                    Text('LEÇON DU JOUR • ${dl.name.toUpperCase()}',
                        style: const TextStyle(
                            color: Af.gold, fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 0.8)),
                    const Spacer(),
                    Text(dl.flag, style: const TextStyle(fontSize: 22)),
                  ],
                ),
                const SizedBox(height: 10),
                Text(dp[0], style: const TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 2),
                Text(dp[1],
                    style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
                if (dp[2].isNotEmpty)
                  Text('Prononciation : ${dp[2]}', style: const TextStyle(color: Af.gold, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _kLangs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final sel = i == _sel;
                return ChoiceChip(
                  label: Text('${_kLangs[i].flag} ${_kLangs[i].name}'),
                  selected: sel,
                  selectedColor: Af.navy,
                  labelStyle: TextStyle(
                      color: sel ? Colors.white : ThixPolicy.inkDeep, fontWeight: FontWeight.w800, fontSize: 12.5),
                  onSelected: (_) => setState(() => _sel = i),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          for (final p in lang.phrases)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ThixPolicy.card,
                borderRadius: BorderRadius.circular(16),
                boxShadow: ThixPolicy.shadowCard(opacity: 0.05),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p[0], style: ThixPolicy.microStyle),
                        const SizedBox(height: 3),
                        Text(p[1],
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Af.navy)),
                        if (p[2].isNotEmpty)
                          Text(p[2], style: const TextStyle(fontSize: 12, color: Af.terracotta)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy_rounded, size: 20),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: p[1]));
                      _snack(context, 'Copié : ${p[1]}');
                    },
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Text(
            'Ces phrases courantes sont un guide de démarrage. La traduction libre de textes arrive avec l’Assistant THIX IA.',
            style: ThixPolicy.microStyle.copyWith(height: 1.4),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// CHECKLIST DE DÉPART
// ============================================================================
class ChecklistPage extends StatefulWidget {
  const ChecklistPage({super.key});

  @override
  State<ChecklistPage> createState() => _ChecklistPageState();
}

class _ChecklistPageState extends State<ChecklistPage> {
  static const Map<String, List<String>> _data = {
    '📄 Documents': [
      'Passeport valide (vérifier la durée de validité exigée)',
      'Visa / e-Visa / autorisation de voyage',
      'Billets et réservations d’hébergement',
      'Copies numériques et papier des documents',
    ],
    '💰 Argent': [
      'Carte bancaire utilisable à l’étranger',
      'Espèces en monnaie locale ou en devise acceptée',
      'Budget et réserve d’urgence',
    ],
    '🏥 Santé': [
      'Assurance voyage / assistance rapatriement',
      'Carnet de vaccination à jour (selon la destination)',
      'Médicaments personnels et ordonnances',
    ],
    '📶 Connectivité': [
      'Forfait international, eSIM ou SIM locale',
      'Chargeur, adaptateur et batterie externe',
      'Applications hors-ligne (cartes, traduction)',
    ],
    '🛡️ Sécurité': [
      'Numéros d’urgence et de l’ambassade enregistrés',
      'Itinéraire partagé avec un proche',
      'Consulter les conseils aux voyageurs de la destination',
    ],
  };

  final Set<String> _done = {};

  @override
  Widget build(BuildContext context) {
    final total = _data.values.fold<int>(0, (a, b) => a + b.length);
    return Scaffold(
      backgroundColor: ThixPolicy.surfaceSoft,
      appBar: AppBar(
        backgroundColor: Af.navy,
        foregroundColor: Colors.white,
        title: const Text('Checklist de départ', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Af.navy, Af.navyDeep]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${_done.length} / $total prêts',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20)),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: total == 0 ? 0 : _done.length / total,
                  backgroundColor: Colors.white24,
                  color: Af.gold,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (final e in _data.entries)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: ThixPolicy.card,
                borderRadius: BorderRadius.circular(18),
                boxShadow: ThixPolicy.shadowCard(opacity: 0.05),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                    child: Text(e.key, style: ThixPolicy.titleStyle.copyWith(fontWeight: FontWeight.w900)),
                  ),
                  for (final item in e.value)
                    CheckboxListTile(
                      dense: true,
                      activeColor: Af.green,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _done.contains(item),
                      title: Text(item, style: const TextStyle(fontSize: 13.5)),
                      onChanged: (v) => setState(() {
                        if (v == true) {
                          _done.add(item);
                        } else {
                          _done.remove(item);
                        }
                      }),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================================
// ITINÉRAIRE MULTI-PAYS
// ============================================================================
class ItineraryPage extends StatefulWidget {
  final String? startCode;
  const ItineraryPage({super.key, this.startCode});

  @override
  State<ItineraryPage> createState() => _ItineraryPageState();
}

class _ItineraryPageState extends State<ItineraryPage> {
  late final List<String> _stops = [if (widget.startCode != null) widget.startCode!];

  Future<void> _add() async {
    final res = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CountryPickerSheet(selected: null),
    );
    if (res == null || res.isEmpty) return;
    if (_stops.contains(res)) {
      _snack(context, 'Ce pays est déjà dans l’itinéraire');
      return;
    }
    setState(() => _stops.add(res));
  }

  String get _summary =>
      _stops.map((c) => countryByCode(c)?.name ?? c).join(' → ');

  @override
  Widget build(BuildContext context) {
    final regions = _stops.map((c) => countryByCode(c)?.region).whereType<String>().toSet();
    return Scaffold(
      backgroundColor: ThixPolicy.surfaceSoft,
      appBar: AppBar(
        backgroundColor: Af.navy,
        foregroundColor: Colors.white,
        title: const Text('Itinéraire multi-pays', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (_stops.length > 1)
            IconButton(
              icon: const Icon(Icons.copy_rounded),
              tooltip: 'Copier',
              onPressed: () {
                Clipboard.setData(ClipboardData(text: 'Mon itinéraire : $_summary'));
                _snack(context, 'Itinéraire copié');
              },
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Af.gold,
        foregroundColor: Af.navyDeep,
        onPressed: _add,
        icon: const Icon(Icons.add_location_alt_rounded),
        label: const Text('Ajouter un pays', style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: _stops.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🧭', style: TextStyle(fontSize: 64)),
                    const SizedBox(height: 10),
                    Text(
                      'Créez votre parcours : ajoutez les pays dans l’ordre de votre voyage (ex : RD Congo, Rwanda, Kenya, Tanzanie).',
                      textAlign: TextAlign.center,
                      style: ThixPolicy.bodyStyle.copyWith(height: 1.4),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Af.navy, Af.navyDeep]),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _stops.map((c) => countryByCode(c)?.flag ?? '').join('  →  '),
                          style: const TextStyle(fontSize: 22),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${_stops.length} pays',
                              style: const TextStyle(color: Af.gold, fontWeight: FontWeight.w900)),
                          Text('${regions.length} région(s)',
                              style: const TextStyle(color: Colors.white70, fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ReorderableListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                    itemCount: _stops.length,
                    onReorder: (a, b) => setState(() {
                      if (b > a) b--;
                      _stops.insert(b, _stops.removeAt(a));
                    }),
                    itemBuilder: (_, i) {
                      final c = countryByCode(_stops[i]);
                      return Container(
                        key: ValueKey(_stops[i]),
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: ThixPolicy.card,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: ThixPolicy.shadowCard(opacity: 0.05),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Af.navy,
                            child: Text('${i + 1}', style: const TextStyle(color: Colors.white)),
                          ),
                          title: Text('${c?.flag ?? ''}  ${c?.name ?? _stops[i]}',
                              style: const TextStyle(fontWeight: FontWeight.w900)),
                          subtitle: Text('Capitale : ${c?.capital ?? '—'}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Formalités',
                                icon: const Icon(Icons.badge_rounded, color: Af.royal),
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => AfricaListPage(
                                      title: 'Formalités',
                                      kinds: const ['visa', 'embassy'],
                                      countryCode: _stops[i],
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close_rounded, color: ThixPolicy.danger),
                                onPressed: () => setState(() => _stops.removeAt(i)),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
