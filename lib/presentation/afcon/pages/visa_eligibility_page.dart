// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/visa_eligibility_page.dart
// 🛂 PAGE VISA CAN 2027 — 195 pays · design clair pro
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

final userRoleProvider = StateProvider<String>((ref) => 'admin');
final visaServiceProvider = Provider<VisaEligibilityService>((ref) {
  final svc = VisaEligibilityService();
  ref.onDispose(svc.dispose);
  return svc;
});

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
    if (!_formKey.currentState!.validate()) return;
    if (_nationality == null || _residence == null) {
      setState(() => _error = 'Sélectionnez votre nationalité et résidence.');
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
      // Scroll automatique vers les résultats
      await Future.delayed(const Duration(milliseconds: 150));
      if (_result != null) _tabCtrl.animateTo(1);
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
    final isAdmin = ref.watch(userRoleProvider) == 'admin';
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: _kText),
        title: const Text('Éligibilité Visa CAN 2027',
            style: TextStyle(color: _kText, fontWeight: FontWeight.bold, fontSize: 16)),
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: _kGreen),
            tooltip: 'Historique',
            onPressed: _openHistory,
          ),
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings, color: _kRed),
              tooltip: 'Espace Admin',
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
            child: DefaultTabController(
              length: 3,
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
                      tabs: const [
                        Tab(text: 'Formulaire', icon: Icon(Icons.edit_note)),
                        Tab(text: 'Résultats', icon: Icon(Icons.check_circle)),
                        Tab(text: 'Guides', icon: Icon(Icons.book)),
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
                          onPurpose: (v) => setState(() => _purpose = v),
                          onStayDays: (v) => setState(() => _stayDays = v),
                          onHasPassport: (v) =>
                              setState(() => _hasPassport = v),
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
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAssistant,
        backgroundColor: _kGreen,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.support_agent),
        label: const Text('Assistant', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🚨 BANDEAU MULTILINGUE (5 langues)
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
            Text("⚠️ Assistance 100% gratuite, aucun paiement accepté.  |  ",
                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
            Text("⚠️ Free assistance, no payment accepted.  |  ",
                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
            Text("⚠️ Usaidizi wa bure, hakuna malipo.  |  ",
                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
            Text("⚠️ Assistência gratuita, sem pagamentos.  |  ",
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
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: widget.formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SectionHeader(title: 'Informations personnelles', icon: Icons.person),
            const SizedBox(height: 12),
            _CountryField(
              label: 'Nationalité',
              value: widget.nationality,
              onChanged: widget.onNationality,
            ),
            const SizedBox(height: 12),
            _CountryField(
              label: 'Pays de résidence',
              value: widget.residence,
              onChanged: widget.onResidence,
            ),
            const SizedBox(height: 20),
            _SectionHeader(title: 'Voyage', icon: Icons.flight),
            const SizedBox(height: 12),
            _dropdown(
              'Motif du voyage',
              widget.purpose,
              const [
                'Match attendance',
                'Tourism',
                'Business',
                'Family visit',
                'Transit',
              ],
              (v) => widget.onPurpose(v ?? 'Tourism'),
            ),
            const SizedBox(height: 12),
            _StaySlider(
              value: widget.stayDays,
              onChanged: widget.onStayDays,
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Passeport valide 6+ mois',
                  style: TextStyle(color: _kText, fontSize: 14, fontWeight: FontWeight.w600)),
              subtitle: const Text('Obligatoire pour voyager',
                  style: TextStyle(color: _kFaint, fontSize: 11)),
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
                label: Text(widget.loading
                    ? 'Vérification en cours…'
                    : 'Vérifier mon éligibilité'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  textStyle:
                      const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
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
                    widget.value?.nameFr ?? 'Sélectionner…',
                    style: TextStyle(
                      color: widget.value == null ? _kFaint : _kText,
                      fontSize: 14,
                      fontWeight:
                          widget.value == null ? FontWeight.normal : FontWeight.w600,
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
                hintText: 'Rechercher un pays (nom, ISO2, ISO3)…',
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
                const Text('${CountryInfo.all.length} pays',
                    style: TextStyle(color: _kFaint, fontSize: 11)),
                const Spacer(),
                Text('${_results.length} résultat${_results.length > 1 ? 's' : ''}',
                    style: const TextStyle(color: _kGreen, fontSize: 11, fontWeight: FontWeight.bold)),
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
                        fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                        color: selected ? _kGreen : _kText,
                      )),
                  subtitle: Text('${c.iso2} · ${c.iso3} · ${c.region}',
                      style: const TextStyle(color: _kFaint, fontSize: 11)),
                  trailing: selected
                      ? const Icon(Icons.check_circle, color: _kGreen, size: 18)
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Durée du séjour',
                style: TextStyle(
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
              child: Text('$value jour${value > 1 ? 's' : ''}',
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
          onChanged: (v) => onChanged(v.round()),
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
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.travel_explore, size: 64, color: _kFaint),
              SizedBox(height: 12),
              Text('Remplissez le formulaire pour vérifier votre éligibilité',
                  style: TextStyle(color: _kFaint, fontSize: 14),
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
              colors: [_kGreen.withOpacity(0.08), _kLime.withOpacity(0.08)],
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
                    const Text('Résumé',
                        style: TextStyle(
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
                    Text(
                        'Vérifié le ${_formatDate(result!.checkedAt)}',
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
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.auto_awesome, color: _kOrange, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '💡 East Africa Tourist Visa (EATV) disponible\n'
                      '1 visa unique → KE + TZ + UG + RW + BI · ~100 USD · 90 jours',
                      style: TextStyle(
                          color: _kText, fontSize: 11, height: 1.4),
                    ),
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
                Text(dest?.flag ?? '🌍', style: const TextStyle(fontSize: 28)),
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    result.eligible ? 'ÉLIGIBLE' : 'NON ÉLIGIBLE',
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
                          label: 'Délai',
                          value: result.processingTime,
                          icon: Icons.schedule),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _InfoChip(
                          label: 'Coût',
                          value: result.cost,
                          icon: Icons.attach_money),
                    ),
                    if (result.stayLimitDays != null) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: _InfoChip(
                            label: 'Séjour max',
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
                        const Icon(Icons.info_outline, color: _kCyan, size: 14),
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
                  const Text('📄 Documents requis',
                      style: TextStyle(
                          color: _kGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  for (final d in result.requiredDocuments) _bullet(d, _kGreen),
                ],
                if (result.steps.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('🚀 Étapes à suivre',
                      style: TextStyle(
                          color: _kGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  for (var i = 0; i < result.steps.length; i++)
                    _step(i + 1, result.steps[i]),
                ],
                if (result.warnings.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('⚠️ Avertissements',
                      style: TextStyle(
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
                      onPressed: () =>
                          launchUrl(Uri.parse(result.officialUrl),
                              mode: LaunchMode.externalApplication),
                      icon: const Icon(Icons.open_in_new, size: 14),
                      label: const Text('Site officiel'),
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
            decoration: const BoxDecoration(
                color: _kGreen, shape: BoxShape.circle),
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
                  style: const TextStyle(color: _kFaint, fontSize: 9, letterSpacing: 0.3)),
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
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Guides officiels CAN 2027',
            style: TextStyle(
                color: _kText, fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        for (final dest in DestinationCountry.values)
          _GuideCard(
            flag: dest == DestinationCountry.kenya
                ? '🇰🇪'
                : dest == DestinationCountry.tanzania
                    ? '🇹🇿'
                    : '🇺🇬',
            country: dest.label,
            capital: dest.capital,
            url: dest == DestinationCountry.kenya
                ? 'https://www.etakenya.go.ke'
                : dest == DestinationCountry.tanzania
                    ? 'https://visa.immigration.go.tz'
                    : 'https://visas.immigration.go.ug',
          ),
        const SizedBox(height: 20),
        const Text('Visa commun',
            style: TextStyle(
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
              const Row(
                children: [
                  Icon(Icons.auto_awesome, color: _kOrange, size: 20),
                  SizedBox(width: 8),
                  Text('East Africa Tourist Visa (EATV)',
                      style: TextStyle(
                          color: _kText,
                          fontSize: 14,
                          fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Un visa unique pour voyager dans 5 pays : Kenya, Tanzanie, '
                'Ouganda, Rwanda, Burundi. Idéal pour les supporters qui '
                'souhaitent suivre plusieurs matchs.',
                style: TextStyle(
                    color: _kText, fontSize: 12, height: 1.4),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: const [
                  _Tag(text: '100 USD', color: _kGreen),
                  _Tag(text: '90 jours', color: _kCyan),
                  _Tag(text: '5 pays', color: _kOrange),
                  _Tag(text: 'Multi-entrées', color: _kLime),
                ],
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => launchUrl(
                    Uri.parse('https://www.eac.int/east-african-tourist-visa'),
                    mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.open_in_new, size: 14),
                label: const Text('Site officiel EAC'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _kGreen,
                  side: const BorderSide(color: _kGreen),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text('Rappels importants',
            style: TextStyle(
                color: _kText, fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        _ReminderTile(
          icon: Icons.vaccines,
          title: 'Vaccination fièvre jaune',
          subtitle: 'Certificat international obligatoire',
          color: _kRed,
        ),
        _ReminderTile(
          icon: Icons.health_and_safety,
          title: 'Prophylaxie paludisme',
          subtitle: 'Recommandée pour les 3 pays hôtes',
          color: _kOrange,
        ),
        _ReminderTile(
          icon: Icons.shield,
          title: 'Assurance voyage',
          subtitle: 'Fortement recommandée (rapatriement inclus)',
          color: _kCyan,
        ),
        _ReminderTile(
          icon: Icons.event_seat,
          title: 'Billet de match',
          subtitle: 'Imprimez votre confirmation de billet CAN 2027',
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
                Text('Capitale : $capital',
                    style: const TextStyle(color: _kMuted, fontSize: 11)),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: () => launchUrl(Uri.parse(url),
                mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.open_in_new, size: 13),
            label: const Text('Officiel',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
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
// 🕓 SHEET HISTORIQUE
// ═══════════════════════════════════════════════════════════════════════════

class _HistorySheet extends StatefulWidget {
  const _HistorySheet({required this.svc});
  final VisaEligibilityService svc;

  @override
  State<_HistorySheet> createState() => _HistorySheetState();
}

class _HistorySheetState extends State<_HistorySheet> {
  late List<VisaEligibilityResponse> _items;

  @override
  void initState() {
    super.initState();
    _items = widget.svc.history.reversed.toList();
  }

  @override
  Widget build(BuildContext context) {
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
                const Expanded(
                  child: Text('Historique des vérifications',
                      style: TextStyle(
                          color: _kText,
                          fontSize: 14,
                          fontWeight: FontWeight.bold)),
                ),
                if (_items.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      setState(() {
                        widget.svc.clearHistory();
                        _items = [];
                      });
                    },
                    child: const Text('Effacer',
                        style: TextStyle(color: _kRed, fontSize: 12)),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: _kLine),
          Expanded(
            child: _items.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                          'Aucune vérification dans l\'historique.',
                          style: TextStyle(color: _kFaint, fontSize: 13),
                          textAlign: TextAlign.center),
                    ),
                  )
                : ListView.builder(
                    itemCount: _items.length,
                    itemBuilder: (context, i) {
                      final r = _items[i];
                      final eligible = r.results.every((e) => e.eligible);
                      return ListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        leading: CircleAvatar(
                          backgroundColor:
                              eligible ? _kGreen.withOpacity(0.15) : _kRed.withOpacity(0.15),
                          child: Icon(
                              eligible ? Icons.check : Icons.close,
                              color: eligible ? _kGreen : _kRed,
                              size: 18),
                        ),
                        title: Text(
                            '${r.nationality} → ${r.results.map((e) => e.countryName).join(', ')}',
                            style: const TextStyle(
                                color: _kText,
                                fontSize: 13,
                                fontWeight: FontWeight.w600)),
                        subtitle: Text(
                            '${r.results.length} destination${r.results.length > 1 ? 's' : ''} · ${_formatDate(r.checkedAt)}',
                            style: const TextStyle(color: _kFaint, fontSize: 11)),
                        trailing: const Icon(Icons.chevron_right,
                            color: _kFaint, size: 18),
                        onTap: () {
                          Navigator.pop(context);
                          // Scroll vers l'onglet résultats
                        },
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
// 🤖 SHEET ASSISTANT
// ═══════════════════════════════════════════════════════════════════════════

class _AssistantSheet extends StatelessWidget {
  const _AssistantSheet({required this.svc, this.nationality});
  final VisaEligibilityService svc;
  final CountryInfo? nationality;

  @override
  Widget build(BuildContext context) {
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
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Assistant Visa',
                          style: TextStyle(
                              color: _kText,
                              fontSize: 14,
                              fontWeight: FontWeight.bold)),
                      Text('Réponses rapides aux questions fréquentes',
                          style: TextStyle(color: _kFaint, fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _kLine),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _FaqTile(
                  question: 'Quel visa pour assister aux matchs CAN 2027 ?',
                  answer:
                      'Le visa touristique standard suffit pour la plupart des nationalités. '
                      'Certains pays bénéficient de l\'exemption de visa ou du visa à l\'arrivée. '
                      'Vérifiez votre éligibilité avec le formulaire.',
                ),
                _FaqTile(
                  question: 'Qu\'est-ce que le East Africa Tourist Visa ?',
                  answer:
                      'Un visa unique (~100 USD) valable 90 jours pour le Kenya, '
                      'la Tanzanie, l\'Ouganda, le Rwanda et le Burundi. '
                      'Idéal pour les supporters multi-pays.',
                ),
                _FaqTile(
                  question: 'Faut-il un certificat de fièvre jaune ?',
                  answer:
                      'Oui, le certificat international de vaccination contre la fièvre jaune '
                      'est obligatoire pour entrer dans les 3 pays hôtes.',
                ),
                _FaqTile(
                  question: 'Combien de temps avant le départ demander le visa ?',
                  answer:
                      'Au moins 2 à 4 semaines avant le départ. Certains visas '
                      'électroniques sont délivrés en 3 à 5 jours ouvrés.',
                ),
                _FaqTile(
                  question: 'Le service est-il payant ?',
                  answer:
                      'Non, ce service est 100 % gratuit. Aucun paiement ne sera jamais demandé. '
                      'Les frais de visa officiels sont payés directement sur les sites gouvernementaux.',
                ),
                _FaqTile(
                  question: 'Que faire si mon visa est refusé ?',
                  answer:
                      'Contactez l\'ambassade ou le consulat du pays concerné. '
                      'Vérifiez les motifs de refus et les possibilités de recours. '
                      'Ne payez jamais un intermédiaire non officiel.',
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _kYellow.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _kYellow),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: _kOrange, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Ce service est informatif. Les décisions finales '
                      'appartiennent aux autorités consulaires.',
                      style: TextStyle(
                          color: _kText, fontSize: 11, height: 1.3),
                    ),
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

class _FaqTile extends StatelessWidget {
  const _FaqTile({required this.question, required this.answer});
  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: _kGreen.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.help_outline,
                    color: _kGreen, size: 14),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(question,
                    style: const TextStyle(
                        color: _kText,
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(answer,
              style: const TextStyle(color: _kMuted, fontSize: 11.5, height: 1.4)),
        ],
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
