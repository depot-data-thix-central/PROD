import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/visa_models.dart';
import '../services/visa_eligibility_service.dart';

const _kGreen = Color(0xFF006B3F);
const _kYellow = Color(0xFFFFD500);
const _kRed = Color(0xFFE5322D);
const _kText = Color(0xFF0B3B2B);
const _kMuted = Color(0xFF4A6A5C);
const _kFaint = Color(0xFF8AA196);
const _kLine = Color(0x1F006B3F);

class VisaEligibilitySheet extends StatefulWidget {
  const VisaEligibilitySheet({super.key});

  static Future<void> show(BuildContext ctx) => showModalBottomSheet(
        context: ctx,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const VisaEligibilitySheet(),
      );

  @override
  State<VisaEligibilitySheet> createState() => _VisaEligibilitySheetState();
}

class _VisaEligibilitySheetState extends State<VisaEligibilitySheet> {
  final _svc = VisaEligibilityService(supabase: Supabase.instance.client);

  // Form
  String _nationality = 'France';
  String _residence = 'France';
  String _purpose = 'Tourism';
  int _stayDays = 21;
  bool _hasPassport = true;

  bool _loading = false;
  String? _error;
  VisaEligibilityResponse? _result;

  static const _countries = [
    'France', 'Belgium', 'Canada', 'USA', 'UK', 'Germany', 'Morocco',
    'Nigeria', 'South Africa', 'Senegal', 'Ivory Coast', 'Brazil', 'India',
    'China', 'Japan', 'Kenya', 'Tanzania', 'Uganda', 'Other',
  ];

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });
    try {
      // ✅ Utilise l'adaptateur "legacy" (retourne VisaEligibilityResponse)
      final res = await _svc.checkLegacy(
        nationality: _nationality,
        residence: _residence,
        purpose: _purpose,
        stayDays: _stayDays,
        hasPassport: _hasPassport,
      );
      if (!mounted) return;
      setState(() => _result = res);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          height: h * 0.9,
          decoration: const BoxDecoration(
            color: Color(0xF2FFFFFF),
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: Column(
            children: [
              _handle(),
              _header(),
              const Divider(height: 1, color: _kLine),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
                  child: _result == null ? _form() : _results(_result!),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _handle() => Center(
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

  Widget _header() => Padding(
        padding: const EdgeInsets.fromLTRB(18, 2, 18, 10),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _kGreen.withOpacity(0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.travel_explore_rounded,
                  color: _kGreen, size: 20),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Vérification d\'éligibilité visa',
                    style: TextStyle(
                      color: _kText,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    'IA + sources officielles en temps réel',
                    style: TextStyle(color: _kFaint, fontSize: 10.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  // ── Formulaire ──
  Widget _form() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _dropdown('Nationalité', _nationality, _countries,
              (v) => setState(() => _nationality = v!)),
          const SizedBox(height: 10),
          _dropdown('Pays de résidence', _residence, _countries,
              (v) => setState(() => _residence = v!)),
          const SizedBox(height: 10),
          _dropdown(
              'Motif du voyage',
              _purpose,
              const [
                'Tourism',
                'Business',
                'Family',
                'Transit',
                'Match attendance'
              ],
              (v) => setState(() => _purpose = v!)),
          const SizedBox(height: 10),
          Text(
            'Durée du séjour : $_stayDays jours',
            style: const TextStyle(
              color: _kText,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
          Slider(
            value: _stayDays.toDouble(),
            min: 1,
            max: 90,
            divisions: 89,
            activeColor: _kGreen,
            label: '$_stayDays jours',
            onChanged: (v) => setState(() => _stayDays = v.round()),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Passeport valide 6+ mois',
              style: TextStyle(
                color: _kText,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            value: _hasPassport,
            activeColor: _kGreen,
            onChanged: (v) => setState(() => _hasPassport = v),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: _kGreen,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: _loading ? null : _submit,
            icon: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.search_rounded, size: 18),
            label: Text(
              _loading ? 'Analyse en cours…' : 'Vérifier mon éligibilité',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _kRed.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _kRed.withOpacity(0.3)),
              ),
              child: Text(
                _error!,
                style: const TextStyle(color: _kRed, fontSize: 11.5),
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Text(
            '🔒 Les résultats proviennent des sites gouvernementaux officiels '
            'via l\'IA. Vérifiez toujours avant de voyager.',
            style: TextStyle(color: _kFaint, fontSize: 10, height: 1.4),
          ),
        ],
      );

  Widget _dropdown(
    String label,
    String value,
    List<String> items,
    ValueChanged<String?> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _kMuted,
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          value: value,
          isExpanded: true,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _kLine),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _kLine),
            ),
          ),
          style: const TextStyle(color: _kText, fontSize: 12.5),
          items: items
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  // ── Résultats ──
  Widget _results(VisaEligibilityResponse r) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _kYellow.withOpacity(0.18),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _kYellow.withOpacity(0.6)),
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome_rounded,
                    color: _kGreen, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    r.summary,
                    style: const TextStyle(
                      color: _kText,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (final v in r.results) ...[
            _countryCard(v),
            const SizedBox(height: 12),
          ],
          OutlinedButton.icon(
            onPressed: () => setState(() {
              _result = null;
              _error = null;
            }),
            style: OutlinedButton.styleFrom(
              foregroundColor: _kGreen,
              side: BorderSide(color: _kGreen.withOpacity(0.4)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text(
              'Nouvelle vérification',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
        ],
      );

  Widget _countryCard(VisaResult v) {
    final ok = v.eligible == true;
    final maybe = v.eligible == null;
    final color = ok ? _kGreen : (maybe ? _kYellow : _kRed);
    final icon = ok
        ? Icons.check_circle_rounded
        : (maybe ? Icons.help_rounded : Icons.cancel_rounded);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.4), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _kGreen.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(15)),
            ),
            child: Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    v.countryName,
                    style: const TextStyle(
                      color: _kText,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    ok
                        ? 'ÉLIGIBLE'
                        : (maybe ? 'À VÉRIFIER' : 'NON ÉLIGIBLE'),
                    style: TextStyle(
                      color: color,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _kv('Type', '${v.visaType.emoji} ${v.visaType.label}'),
                    _kv('Délai', v.processingTime),
                    _kv('Coût', v.cost),
                  ],
                ),
                if (v.stayLimitDays != null) ...[
                  const SizedBox(height: 8),
                  _kv('Séjour max', '${v.stayLimitDays} jours'),
                ],
                if (v.requiredDocuments.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    '📄 Documents requis',
                    style: TextStyle(
                      color: _kGreen,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final d in v.requiredDocuments) _bullet(d),
                ],
                if (v.steps.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    '🚀 Étapes',
                    style: TextStyle(
                      color: _kGreen,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final s in v.steps) _bullet(s),
                ],
                if (v.warnings.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  for (final w in v.warnings)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: _kRed,
                            size: 14,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              w,
                              style: const TextStyle(
                                color: _kRed,
                                fontSize: 10.5,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                if (v.officialUrl.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      backgroundColor: _kGreen.withOpacity(0.08),
                      foregroundColor: _kGreen,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () async {
                      final uri = Uri.tryParse(v.officialUrl);
                      if (uri != null) {
                        await launchUrl(
                          uri,
                          mode: LaunchMode.externalApplication,
                        );
                      }
                    },
                    icon: const Icon(Icons.open_in_new_rounded, size: 14),
                    label: const Text(
                      'Site officiel',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.verified_rounded,
                        color: _kFaint, size: 12),
                    const SizedBox(width: 4),
                    Text(
                      'Confiance IA : ${(v.confidence * 100).toStringAsFixed(0)}%',
                      style: const TextStyle(
                        color: _kFaint,
                        fontSize: 9.5,
                      ),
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

  Widget _kv(String k, String v) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              k,
              style: const TextStyle(
                color: _kFaint,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              v,
              style: const TextStyle(
                color: _kText,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );

  Widget _bullet(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 5),
              width: 5,
              height: 5,
              decoration: const BoxDecoration(
                color: _kYellow,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                t,
                style: const TextStyle(
                  color: _kMuted,
                  fontSize: 11,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      );
}
