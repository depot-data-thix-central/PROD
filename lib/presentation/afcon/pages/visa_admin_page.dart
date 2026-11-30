import 'package:flutter/material.dart';
import '../services/visa_eligibility_service.dart';

const _kText = Color(0xFF0B3B2B);
const _kMuted = Color(0xFF4A6A5C);
const _kGreen = Color(0xFF006B3F);
const _kYellow = Color(0xFFFFD500);

class VisaAdminPage extends StatefulWidget {
  const VisaAdminPage({super.key});

  @override
  State<VisaAdminPage> createState() => _VisaAdminPageState();
}

class _VisaAdminPageState extends State<VisaAdminPage> {
  final _svc = VisaEligibilityService();
  List<Map<String, dynamic>> _requests = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final reqs = await _svc.getAssistanceRequests();
    if (mounted) setState(() { _requests = reqs; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Espace Admin - Demandes', style: TextStyle(color: _kText, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: _kText),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _kGreen))
          : _requests.isEmpty
              ? const Center(child: Text('Aucune demande d\'assistance pour le moment.', style: TextStyle(color: _kMuted)))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _requests.length,
                  itemBuilder: (_, i) {
                    final req = _requests[i];
                    final date = DateTime.parse(req['date']).toLocal().toString().split('.')[0];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Colors.black12)),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Nationalité : ${req['nationality']}', style: const TextStyle(fontWeight: FontWeight.bold, color: _kText)),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(color: _kYellow.withOpacity(0.2), borderRadius: BorderRadius.circular(6)),
                                  child: Text(req['status'] ?? 'En attente', style: const TextStyle(color: _kText, fontSize: 10, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(date, style: const TextStyle(color: _kMuted, fontSize: 10)),
                            const Divider(),
                            Text(req['message'] ?? '', style: const TextStyle(color: _kText, fontSize: 13)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
