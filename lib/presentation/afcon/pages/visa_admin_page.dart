// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/visa_admin_page.dart
// 👨‍💼 ADMIN VISA — Gestion règles + demandes avec IA Tavily+Mistral
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert'; // ✅ AJOUTER pour jsonDecode
import '../core/afcon_light_theme.dart';
import '../models/visa_models.dart';
import '../services/visa_eligibility_service.dart';
import 'visa_eligibility_page.dart';

const _kGreen = Color(0xFF006B3F);
const _kRed = Color(0xFFE5322D);
const _kYellow = Color(0xFFFFD500);
const _kText = Color(0xFF0B3B2B);
const _kMuted = Color(0xFF4A6A5C);
const _kFaint = Color(0xFF8AA196);
const _kLine = Color(0x1F006B3F);

class VisaAdminPage extends ConsumerStatefulWidget {
  const VisaAdminPage({super.key});

  @override
  ConsumerState<VisaAdminPage> createState() => _VisaAdminPageState();
}

class _VisaAdminPageState extends ConsumerState<VisaAdminPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl = TabController(length: 3, vsync: this);

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: _kText),
        title: const Text('Admin Visa',
            style: TextStyle(color: _kText, fontWeight: FontWeight.bold)),
        bottom: TabBar(
          controller: _tabCtrl,
          labelColor: _kGreen,
          unselectedLabelColor: _kFaint,
          indicatorColor: _kGreen,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          tabs: const [
            Tab(text: 'Overrides', icon: Icon(Icons.tune)),
            Tab(text: 'Assistance', icon: Icon(Icons.support_agent)),
            Tab(text: 'Stats', icon: Icon(Icons.analytics)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _OverridesTab(svc: ref.read(visaServiceProvider)),
          _AssistanceTab(svc: ref.read(visaServiceProvider)),
          _StatsTab(svc: ref.read(visaServiceProvider)),
        ],
      ),
      floatingActionButton: _tabCtrl.index == 0
          ? FloatingActionButton(
              backgroundColor: _kGreen,
              foregroundColor: Colors.white,
              onPressed: () => _openOverrideSheet(ref.read(visaServiceProvider)),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Future<void> _openOverrideSheet(VisaEligibilityService svc,
      {Map<String, dynamic>? existing}) async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _OverrideSheet(svc: svc, existing: existing),
    );
    if (created == true && mounted) setState(() {});
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚙️ ONGLET OVERRIDES
// ═══════════════════════════════════════════════════════════════════════════

class _OverridesTab extends StatefulWidget {
  const _OverridesTab({required this.svc});
  final VisaEligibilityService svc;

  @override
  State<_OverridesTab> createState() => _OverridesTabState();
}

class _OverridesTabState extends State<_OverridesTab> {
  List<Map<String, dynamic>>? _overrides;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await widget.svc.listOverrides();
    if (!mounted) return;
    setState(() {
      _overrides = rows;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: _kGreen));
    }
    if (_overrides == null || _overrides!.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.tune, size: 64, color: _kFaint),
            SizedBox(height: 12),
            Text('Aucun override configuré',
                style: TextStyle(color: _kFaint, fontSize: 14)),
            SizedBox(height: 6),
            Text('Appuyez sur + pour ajouter une règle personnalisée',
                style: TextStyle(color: _kFaint, fontSize: 12)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      color: _kGreen,
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _overrides!.length,
        itemBuilder: (context, i) {
          final row = _overrides![i];
          final dest = DestinationCountry.values.firstWhere(
              (d) => d.iso2 == row['destination'],
              orElse: () => DestinationCountry.kenya);
          final nat = CountryInfo.byIso2(row['nationality'] as String);
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _kLine),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: const Offset(0, 2)),
              ],
            ),
            child: ListTile(
              leading: Text(nat?.flag ?? '🌍', style: const TextStyle(fontSize: 24)),
              title: Text('${nat?.nameFr ?? row['nationality']} → ${dest.label}',
                  style: const TextStyle(color: _kText, fontSize: 14, fontWeight: FontWeight.bold)),
              subtitle: Text('${row['visa_type']} · ${row['eligible'] == 1 ? 'Éligible' : 'Non éligible'}',
                  style: const TextStyle(color: _kFaint, fontSize: 12)),
              trailing: PopupMenuButton<String>(
                onSelected: (action) async {
                  if (action == 'delete') {
                    await widget.svc.deleteOverride(dest, row['nationality'] as String);
                    _load();
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'delete', child: Text('Supprimer', style: TextStyle(color: _kRed))),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _OverrideSheet extends StatefulWidget {
  const _OverrideSheet({required this.svc, this.existing});
  final VisaEligibilityService svc;
  final Map<String, dynamic>? existing;

  @override
  State<_OverrideSheet> createState() => _OverrideSheetState();
}

class _OverrideSheetState extends State<_OverrideSheet> {
  DestinationCountry _dest = DestinationCountry.kenya;
  CountryInfo? _nat;
  VisaType _type = VisaType.evisa;
  bool _eligible = true;
  final _processingCtrl = TextEditingController();
  final _costCtrl = TextEditingController();
  final _stayCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  final _docsCtrl = TextEditingController();
  final _stepsCtrl = TextEditingController();
  final _warningsCtrl = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _dest = DestinationCountry.values.firstWhere((d) => d.iso2 == e['destination'], orElse: () => DestinationCountry.kenya);
      _nat = CountryInfo.byIso2(e['nationality'] as String);
      _type = VisaType.parse(e['visa_type'] as String?);
      _eligible = (e['eligible'] as int?) == 1;
      _processingCtrl.text = (e['processing_time'] as String?) ?? '';
      _costCtrl.text = (e['cost'] as String?) ?? '';
      _stayCtrl.text = (e['stay_limit_days'] ?? '').toString();
      _urlCtrl.text = (e['official_url'] as String?) ?? '';
    }
  }

  @override
  void dispose() {
    _processingCtrl.dispose();
    _costCtrl.dispose();
    _stayCtrl.dispose();
    _urlCtrl.dispose();
    _docsCtrl.dispose();
    _stepsCtrl.dispose();
    _warningsCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nat == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sélectionnez une nationalité'), backgroundColor: _kRed));
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.svc.upsertOverride(
        destination: _dest,
        nationality: _nat!.iso2,
        visaType: _type,
        eligible: _eligible,
        processingTime: _processingCtrl.text.isEmpty ? null : _processingCtrl.text,
        cost: _costCtrl.text.isEmpty ? null : _costCtrl.text,
        stayLimitDays: int.tryParse(_stayCtrl.text),
        requiredDocs: _docsCtrl.text.split('\n').where((e) => e.trim().isNotEmpty).toList(),
        steps: _stepsCtrl.text.split('\n').where((e) => e.trim().isNotEmpty).toList(),
        officialUrl: _urlCtrl.text.isEmpty ? null : _urlCtrl.text,
        warnings: _warningsCtrl.text.split('\n').where((e) => e.trim().isNotEmpty).toList(),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Override enregistré'), backgroundColor: _kGreen));
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e'), backgroundColor: _kRed));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      child: Column(
        children: [
          const SizedBox(height: 4),
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 12),
          const Text('Override de règle visa', style: TextStyle(color: _kText, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<DestinationCountry>(
                    value: _dest,
                    decoration: const InputDecoration(labelText: 'Pays de destination', border: OutlineInputBorder()),
                    items: DestinationCountry.values.map((d) => DropdownMenuItem(value: d, child: Text('${d.flag} ${d.label}'))).toList(),
                    onChanged: (v) { if (v != null) setState(() => _dest = v); },
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () async {
                      final picked = await showModalBottomSheet<CountryInfo>(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => CountryPickerSheet(current: _nat),
                      );
                      if (picked != null) setState(() => _nat = picked);
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'Nationalité', border: OutlineInputBorder()),
                      child: Row(children: [
                        Text(_nat?.flag ?? '🌍', style: const TextStyle(fontSize: 18)),
                        const SizedBox(width: 8),
                        Text(_nat?.nameFr ?? 'Sélectionner…', style: TextStyle(color: _nat == null ? _kFaint : _kText, fontSize: 14)),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<VisaType>(
                    value: _type,
                    decoration: const InputDecoration(labelText: 'Type de visa', border: OutlineInputBorder()),
                    items: VisaType.values.map((v) => DropdownMenuItem(value: v, child: Text('${v.emoji} ${v.label}'))).toList(),
                    onChanged: (v) { if (v != null) setState(() => _type = v); },
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Éligible', style: TextStyle(color: _kText, fontSize: 14)),
                    value: _eligible,
                    activeColor: _kGreen,
                    onChanged: (v) => setState(() => _eligible = v),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(controller: _processingCtrl, decoration: const InputDecoration(labelText: 'Délai de traitement', hintText: '3–5 jours ouvrés', border: OutlineInputBorder())),
                  const SizedBox(height: 10),
                  TextFormField(controller: _costCtrl, decoration: const InputDecoration(labelText: 'Coût', hintText: '~50 USD', border: OutlineInputBorder())),
                  const SizedBox(height: 10),
                  TextFormField(controller: _stayCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Séjour max (jours)', hintText: '90', border: OutlineInputBorder())),
                  const SizedBox(height: 10),
                  TextFormField(controller: _urlCtrl, decoration: const InputDecoration(labelText: 'URL officielle', hintText: 'https://...', border: OutlineInputBorder())),
                  const SizedBox(height: 10),
                  TextFormField(controller: _docsCtrl, maxLines: 4, decoration: const InputDecoration(labelText: 'Documents requis (1 par ligne)', alignLabelWithHint: true, border: OutlineInputBorder())),
                  const SizedBox(height: 10),
                  TextFormField(controller: _stepsCtrl, maxLines: 4, decoration: const InputDecoration(labelText: 'Étapes (1 par ligne)', alignLabelWithHint: true, border: OutlineInputBorder())),
                  const SizedBox(height: 10),
                  TextFormField(controller: _warningsCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Avertissements (1 par ligne)', alignLabelWithHint: true, border: OutlineInputBorder())),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save),
              label: Text(_saving ? 'Enregistrement…' : 'Enregistrer'),
              style: ElevatedButton.styleFrom(backgroundColor: _kGreen, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 💬 ONGLET ASSISTANCE AVEC IA
// ═══════════════════════════════════════════════════════════════════════════

class _AssistanceTab extends StatefulWidget {
  const _AssistanceTab({required this.svc});
  final VisaEligibilityService svc;

  @override
  State<_AssistanceTab> createState() => _AssistanceTabState();
}

class _AssistanceTabState extends State<_AssistanceTab> {
  String _status = 'pending';
  List<Map<String, dynamic>>? _requests;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await widget.svc.getAssistanceRequests(status: _status == 'all' ? null : _status);
    if (!mounted) return;
    setState(() {
      _requests = rows;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'pending', label: Text('En attente')),
              ButtonSegment(value: 'answered', label: Text('Répondues')),
              ButtonSegment(value: 'closed', label: Text('Fermées')),
              ButtonSegment(value: 'all', label: Text('Toutes')),
            ],
            selected: {_status},
            onSelectionChanged: (v) {
              setState(() { _status = v.first; _loading = true; });
              _load();
            },
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: _kGreen))
              : _requests == null || _requests!.isEmpty
                  ? const Center(child: Text('Aucune demande', style: TextStyle(color: _kFaint, fontSize: 14)))
                  : RefreshIndicator(
                      color: _kGreen,
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _requests!.length,
                        itemBuilder: (context, i) {
                          final r = _requests![i];
                          final nat = CountryInfo.byIso2(r['nationality'] as String);
                          final hasAi = r['ai_response'] != null;
                          return _AssistanceCard(
                            request: r,
                            nationality: nat,
                            hasAi: hasAi,
                            onAnswer: () async {
                              final resp = await _answerDialog(r);
                              if (resp != null && resp.isNotEmpty) {
                                await widget.svc.answerAssistance(r['id'] as String, resp);
                                _load();
                              }
                            },
                            onClose: () async {
                              await widget.svc.closeAssistance(r['id'] as String);
                              _load();
                            },
                            onViewAi: hasAi
                                ? () => _showAiResponse(r)
                                : null,
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }

  Future<String?> _answerDialog(Map<String, dynamic> r) {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Répondre à ${r['email']}'),
        content: TextField(
          controller: ctrl,
          maxLines: 5,
          decoration: const InputDecoration(hintText: 'Votre réponse…', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            style: ElevatedButton.styleFrom(backgroundColor: _kGreen, foregroundColor: Colors.white),
            child: const Text('Envoyer'),
          ),
        ],
      ),
    );
  }

  void _showAiResponse(Map<String, dynamic> r) {
    final aiResponse = r['ai_response'] as String? ?? '';
    final confidence = (r['ai_confidence'] as num?)?.toDouble() ?? 0.0;
    final tavilyJson = r['tavily_search'] as String?;
    List<Map<String, dynamic>> tavilyResults = [];
    if (tavilyJson != null) {
      try {
        tavilyResults = (jsonDecode(tavilyJson) as List).cast<Map<String, dynamic>>();
      } catch (_) {}
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        child: Column(
          children: [
            const SizedBox(height: 8),
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome, color: _kYellow, size: 20),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('Réponse IA (Mistral)', style: TextStyle(color: _kText, fontSize: 14, fontWeight: FontWeight.bold))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: _kYellow.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                    child: Text('${(confidence * 100).toInt()}%', style: const TextStyle(color: _kText, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: _kLine),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(aiResponse, style: const TextStyle(color: _kText, fontSize: 13, height: 1.5)),
                    if (tavilyResults.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text('Sources Tavily', style: TextStyle(color: _kGreen, fontSize: 12, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      for (final src in tavilyResults)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade300)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(src['title'] ?? '', style: const TextStyle(color: _kText, fontSize: 12, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 4),
                                Text(src['content'] ?? '', style: const TextStyle(color: _kMuted, fontSize: 11, height: 1.3), maxLines: 3, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 4),
                                Text(src['url'] ?? '', style: const TextStyle(color: _kGreen, fontSize: 10), overflow: TextOverflow.ellipsis),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AssistanceCard extends StatelessWidget {
  const _AssistanceCard({
    required this.request,
    required this.nationality,
    required this.hasAi,
    required this.onAnswer,
    required this.onClose,
    this.onViewAi,
  });
  final Map<String, dynamic> request;
  final CountryInfo? nationality;
  final bool hasAi;
  final VoidCallback onAnswer;
  final VoidCallback onClose;
  final VoidCallback? onViewAi;

  @override
  Widget build(BuildContext context) {
    final color = request['status'] == 'pending' ? _kYellow : request['status'] == 'answered' ? _kGreen : _kFaint;
    final date = DateTime.fromMillisecondsSinceEpoch(request['created_at'] as int);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withOpacity(0.4)), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: const Offset(0, 2))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(nationality?.flag ?? '🌍', style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nationality?.nameFr ?? request['nationality'] as String, style: const TextStyle(color: _kText, fontSize: 14, fontWeight: FontWeight.bold)),
                    Text('${request['email']} · ${request['phone']}', style: const TextStyle(color: _kFaint, fontSize: 11)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                child: Text((request['status'] as String).toUpperCase(), style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 0.3)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(request['message'] as String, style: const TextStyle(color: _kText, fontSize: 12, height: 1.4)),
          const SizedBox(height: 8),
          Text('Reçu le ${_formatDate(date)}', style: const TextStyle(color: _kFaint, fontSize: 10)),
          if (hasAi) ...[
            const SizedBox(height: 8),
            InkWell(
              onTap: onViewAi,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: _kYellow.withOpacity(0.1), borderRadius: BorderRadius.circular(8), border: Border.all(color: _kYellow.withOpacity(0.3))),
                child: const Row(
                  children: [
                    Icon(Icons.auto_awesome, color: _kYellow, size: 14),
                    SizedBox(width: 6),
                    Expanded(child: Text('Réponse IA disponible', style: TextStyle(color: _kText, fontSize: 11, fontWeight: FontWeight.bold))),
                    Icon(Icons.chevron_right, color: _kFaint, size: 16),
                  ],
                ),
              ),
            ),
          ],
          if (request['status'] == 'pending') ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: OutlinedButton.icon(onPressed: onAnswer, icon: const Icon(Icons.reply, size: 14), label: const Text('Répondre'), style: OutlinedButton.styleFrom(foregroundColor: _kGreen, side: const BorderSide(color: _kGreen)))),
                const SizedBox(width: 8),
                Expanded(child: OutlinedButton.icon(onPressed: onClose, icon: const Icon(Icons.close, size: 14), label: const Text('Fermer'), style: OutlinedButton.styleFrom(foregroundColor: _kRed, side: const BorderSide(color: _kRed)))),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📊 ONGLET STATS
// ═══════════════════════════════════════════════════════════════════════════

class _StatsTab extends StatefulWidget {
  const _StatsTab({required this.svc});
  final VisaEligibilityService svc;

  @override
  State<_StatsTab> createState() => _StatsTabState();
}

class _StatsTabState extends State<_StatsTab> {
  List<Map<String, dynamic>>? _history;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await widget.svc.getHistory();
    if (!mounted) return;
    setState(() {
      _history = rows;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: _kGreen));
    }
    if (_history == null || _history!.isEmpty) {
      return const Center(child: Text('Aucune donnée', style: TextStyle(color: _kFaint, fontSize: 14)));
    }

    final total = _history!.length;
    final uniqueNationalities = _history!.map((e) => e['nationality']).toSet().length;
    final avgStay = (_history!.map((e) => e['stay_days'] as int).reduce((a, b) => a + b) / total).round();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Statistiques', style: TextStyle(color: _kText, fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _StatCard(label: 'Total requêtes', value: '$total', icon: Icons.search, color: _kGreen)),
            const SizedBox(width: 8),
            Expanded(child: _StatCard(label: 'Nationalités', value: '$uniqueNationalities', icon: Icons.flag, color: _kYellow)),
            const SizedBox(width: 8),
            Expanded(child: _StatCard(label: 'Séjour moyen', value: '$avgStay j', icon: Icons.calendar_today, color: _kRed)),
          ],
        ),
        const SizedBox(height: 20),
        const Text('Dernières requêtes', style: TextStyle(color: _kText, fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        for (final row in _history!.take(10))
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: _kLine)),
            child: Row(
              children: [
                Text(CountryInfo.byIso2(row['nationality'] as String)?.flag ?? '🌍', style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${row['nationality']} → ${row['stay_days']}j', style: const TextStyle(color: _kText, fontSize: 12, fontWeight: FontWeight.bold)),
                      Text(_formatDate(DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int)), style: const TextStyle(color: _kFaint, fontSize: 10)),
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

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.icon, required this.color});
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: color.withOpacity(0.3))),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: _kMuted, fontSize: 10), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

String _formatDate(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}
