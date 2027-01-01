
// lib/presentation/discovery/discovery_pages/discovery_page.dart
// Page « Découvrir » — 16 modules (ordre cahier §5), filtres rapides,
// personnalisation (intérêts, activation, géo opt-in), Q&R, mentorat reçu.
// Additive : n'altère aucune route ni page existante.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../discovery_models/discovery_item.dart';
import '../discovery_providers/discovery_providers.dart';
import '../discovery_widgets/discovery_tokens.dart';
import '../discovery_sections/discovery_section.dart';

class DiscoveryPage extends ConsumerStatefulWidget {
  final DiscoveryKind? initialKind;
  const DiscoveryPage({super.key, this.initialKind});
  @override
  ConsumerState<DiscoveryPage> createState() => _DiscoveryPageState();
}

class _DiscoveryPageState extends ConsumerState<DiscoveryPage> {
  DiscoveryKind? _only;
  String _qFilter = '';

  @override
  void initState() {
    super.initState();
    _only = widget.initialKind;
  }

  Future<void> _refresh() async {
    HapticFeedback.selectionClick();
    ref.invalidate(discoverySectionProvider);
    ref.invalidate(discoveryActionCountsProvider);
    ref.invalidate(discoveryParticipatedProvider);
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(discoveryPrefsProvider).valueOrNull ?? const DiscoveryPrefs();
    final kinds = _only != null
        ? <DiscoveryKind>[_only!]
        : kDiscoveryOrder.where((k) => prefs.enabled.contains(k.name)).toList();
    return Scaffold(
      backgroundColor: Dsc.surface(context),
      body: SafeArea(
        child: RefreshIndicator(
          color: Dsc.forest,
          backgroundColor: Dsc.card(context),
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            slivers: [
              SliverToBoxAdapter(child: _header(context)),
              SliverToBoxAdapter(child: _kindChips(context)),
              if (_only == DiscoveryKind.question)
                SliverToBoxAdapter(child: _questionActions(context)),
              if (kinds.isEmpty)
                SliverToBoxAdapter(child: _emptyState(context))
              else
                SliverList.builder(
                  itemCount: kinds.length,
                  itemBuilder: (c, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: DiscoverySection(
                      kind: kinds[i],
                      filter: kinds[i] == DiscoveryKind.question ? _qFilter : '',
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 40)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
    child: DscGlass(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(children: [
        IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.arrow_back_rounded, size: 20, color: Dsc.textMain(context))),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Découvrir', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Dsc.textMain(context))),
          Text('Personnes, formations, projets & opportunités', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: Dsc.textSub(context))),
        ])),
        IconButton(tooltip: 'Personnaliser', onPressed: _openPrefs, icon: const Icon(Icons.tune_rounded, size: 19, color: Dsc.forest)),
        IconButton(tooltip: 'Demandes de mentorat', onPressed: _openMentorRequests, icon: const Icon(Icons.psychology_alt_rounded, size: 19, color: Dsc.forest)),
      ]),
    ),
  );

  Widget _kindChips(BuildContext context) => SizedBox(
    height: 34,
    child: ListView(padding: const EdgeInsets.symmetric(horizontal: 14), scrollDirection: Axis.horizontal, children: [
      _chip('Tout', _only == null, () => setState(() { _only = null; _qFilter = ''; })),
      for (final k in kDiscoveryOrder)
        _chip(Dsc.kindMeta(k).label, _only == k, () => setState(() { _only = k; if (k != DiscoveryKind.question) _qFilter = ''; })),
    ]),
  );

  Widget _chip(String label, bool active, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: GestureDetector(
      onTap: () { HapticFeedback.selectionClick(); onTap(); },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12), alignment: Alignment.center,
        decoration: BoxDecoration(color: active ? Dsc.forest : Dsc.card(context), borderRadius: BorderRadius.circular(20), border: Border.all(color: active ? Dsc.forest : Dsc.border(context))),
        child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: active ? Colors.white : Dsc.textSub(context))),
      ),
    ),
  );

  Widget _questionActions(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
    child: Row(children: [
      DscBtn(label: 'Poser une question', icon: Icons.add_rounded, onTap: _askQuestion),
      const SizedBox(width: 8),
      DscBtn(label: 'Sans réponse', primary: _qFilter == 'unanswered', icon: Icons.help_outline_rounded,
        onTap: () => setState(() => _qFilter = _qFilter == 'unanswered' ? '' : 'unanswered')),
    ]),
  );

  Widget _emptyState(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 70, horizontal: 24),
    child: Column(children: [
      Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: Dsc.chipBg(context), shape: BoxShape.circle), child: const Icon(Icons.explore_outlined, size: 30, color: Dsc.forest)),
      const SizedBox(height: 12),
      Text('Aucun module activé', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Dsc.textMain(context))),
      const SizedBox(height: 4),
      Text('Activez les découvertes qui vous intéressent pour personnaliser votre expérience.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, height: 1.4, color: Dsc.textSub(context))),
      const SizedBox(height: 14),
      DscBtn(label: 'Personnaliser mes découvertes', icon: Icons.tune_rounded, onTap: _openPrefs),
    ]),
  );

  void _askQuestion() {
    final title = TextEditingController();
    final body = TextEditingController();
    final sector = TextEditingController();
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
      builder: (ctx) {
        var sending = false;
        return StatefulBuilder(builder: (ctx, setSheet) {
          InputDecoration deco(String hint) => InputDecoration(
            hintText: hint, hintStyle: TextStyle(fontSize: 12, color: Dsc.textSub(ctx)),
            filled: true, fillColor: Dsc.chipBg(ctx), counterText: '',
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          );
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: DscSheetShell(child: SafeArea(child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                const DscHandle(),
                Text('Poser une question', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Dsc.textMain(ctx))),
                const SizedBox(height: 4),
                Text('Restez précis : une question claire obtient de meilleures réponses.', style: TextStyle(fontSize: 11, color: Dsc.textSub(ctx))),
                const SizedBox(height: 12),
                TextField(controller: title, maxLength: 160, style: TextStyle(fontSize: 13, color: Dsc.textMain(ctx)), decoration: deco('Votre question…')),
                const SizedBox(height: 8),
                TextField(controller: body, maxLines: 3, maxLength: 1000, style: TextStyle(fontSize: 13, color: Dsc.textMain(ctx)), decoration: deco('Contexte (optionnel)')),
                const SizedBox(height: 8),
                // ✅ CORRIGÉ : ')' fermant du TextField ajouté (erreur ligne 190).
                TextField(controller: sector, maxLength: 40, style: TextStyle(fontSize: 13, color: Dsc.textMain(ctx)), decoration: deco('Secteur (ex. Finance, Dev…)')),
                const SizedBox(height: 12),
                SizedBox(width: double.infinity, child: DscBtn(
                  label: 'Publier la question', busy: sending, icon: Icons.send_rounded,
                  onTap: () async {
                    if (title.text.trim().length < 5) {
                      ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Question trop courte (5 caractères min.)')));
                      return;
                    }
                    setSheet(() => sending = true);
                    final ok = await ref.read(discoveryServiceProvider).askQuestion(title: title.text, body: body.text, sector: sector.text);
                    if (!ctx.mounted) return;
                    if (ok) {
                      ref.invalidate(discoverySectionProvider);
                      Navigator.pop(ctx);
                      if (mounted) setState(() => _only = DiscoveryKind.question);
                    } else {
                      setSheet(() => sending = false);
                      ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Publication impossible. Réessayez.')));
                    }
                  },
                )),
              ]),
            ))),
          );
        });
      },
    ).whenComplete(() {
      Future.delayed(const Duration(milliseconds: 350), () { title.dispose(); body.dispose(); sector.dispose(); });
    });
  }

  void _openPrefs() {
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
      builder: (_) => SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.8,
        child: DscSheetShell(child: SafeArea(child: Consumer(builder: (ctx, r, __) {
          final p = r.watch(discoveryPrefsProvider).valueOrNull ?? const DiscoveryPrefs();
          return Column(children: [
            const DscHandle(),
            Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text('Personnaliser ma découverte', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: Dsc.textMain(ctx)))),
            SwitchListTile(
              dense: true,
              title: Text('Recommandations locales${p.localCity.isEmpty ? '' : ' (${p.localCity})'}', style: const TextStyle(fontSize: 12.5)),
              subtitle: const Text('Localisation utilisée uniquement avec votre autorisation. Désactivable à tout moment.', style: TextStyle(fontSize: 10.5)),
              value: p.geoEnabled, activeColor: Dsc.forest,
              onChanged: (v) async {
                final ok = await r.read(discoveryPrefsProvider.notifier).setGeo(v);
                if (!ok && ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Localisation indisponible ou refusée')));
                }
                r.invalidate(discoverySectionProvider);
              },
            ),
            Divider(height: 1, color: Dsc.border(ctx)),
            Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Align(alignment: Alignment.centerLeft,
                child: Text('★ = centre d\'intérêt (priorité forte) · interrupteur = module actif', style: TextStyle(fontSize: 10, color: Dsc.textSub(ctx))))),
            Expanded(child: ListView(children: [
              for (final k in kDiscoveryOrder)
                ListTile(dense: true,
                  leading: Icon(Dsc.kindMeta(k).icon, size: 18, color: Dsc.kindMeta(k).fg),
                  title: Text(Dsc.sectionMeta(k).title, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Dsc.textMain(ctx))),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      tooltip: 'Centre d\'intérêt',
                      onPressed: () { r.read(discoveryPrefsProvider.notifier).toggleInterest(k.name); r.invalidate(discoverySectionProvider); },
                      icon: Icon(p.interests.contains(k.name) ? Icons.star_rounded : Icons.star_border_rounded, size: 18, color: Dsc.goldFg),
                    ),
                    Switch(value: p.enabled.contains(k.name), activeColor: Dsc.forest,
                      onChanged: (_) { r.read(discoveryPrefsProvider.notifier).toggleKind(k.name); r.invalidate(discoverySectionProvider); }),
                  ])),
            ])),
          ]);
        }))),
      ),
    );
  }

  void _openMentorRequests() {
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
      builder: (_) {
        final svc = ref.read(discoveryServiceProvider);
        var future = svc.mentorRequestsReceived();
        return SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.6,
          child: DscSheetShell(child: SafeArea(child: StatefulBuilder(builder: (ctx, setSheet) {
            return Column(children: [
              const DscHandle(),
              Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Text('Demandes d\'accompagnement reçues', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Dsc.textMain(ctx)))),
              Expanded(child: FutureBuilder<List<Map<String, dynamic>>>(
                future: future,
                builder: (c, snap) {
                  if (!snap.hasData) return const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Dsc.forest)));
                  final reqs = snap.data!;
                  if (reqs.isEmpty) return Center(child: Text('Aucune demande en attente', style: TextStyle(fontSize: 12, color: Dsc.textSub(ctx))));
                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    itemCount: reqs.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: Dsc.border(ctx)),
                    itemBuilder: (_, i) {
                      final q = reqs[i];
                      final ap = q['applicant'] is Map ? q['applicant'] as Map : const {};
                      return ListTile(
                        title: Text('${ap['display_name'] ?? 'Membre'}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Dsc.textMain(ctx))),
                        subtitle: Text('${q['message'] ?? 'Demande d\'accompagnement'}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(tooltip: 'Accepter', icon: const Icon(Icons.check_circle_rounded, color: Dsc.forest, size: 22),
                            onPressed: () async {
                              final ok = await svc.respondMentorRequest('${q['id']}', true);
                              if (ok) setSheet(() { future = svc.mentorRequestsReceived(); });
                            }),
                          IconButton(tooltip: 'Refuser', icon: const Icon(Icons.cancel_rounded, color: Dsc.live, size: 22),
                            onPressed: () async {
                              final ok = await svc.respondMentorRequest('${q['id']}', false);
                              if (ok) setSheet(() { future = svc.mentorRequestsReceived(); });
                            }),
                        ]),
                      );
                    },
                  );
                },
              )),
            ]);
          }))),
        );
      },
    );
  }
}
