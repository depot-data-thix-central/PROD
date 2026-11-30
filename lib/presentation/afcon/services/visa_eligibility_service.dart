// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/services/visa_eligibility_service.dart
// 🛂 SERVICE VISA CAN 2027 — 195 pays · moteur de règles · cache Hive
// ─ 3 sources de vérité (par ordre de priorité) :
//   1) Override admin (visa_rules_overrides)
//   2) API REST backend (visa_rules)
//   3) Base locale intégrée (règles officielles CAF 2027 codées)
// ─ Historique persisté (SQLite via sqflite ou Hive JSON)
// ─ Notifications FCM admin quand un supporter demande de l'aide
// ─ East Africa Tourist Visa (EATV) : 1 visa → 3 pays (KE/TZ/UG+RW+BI)
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

import '../models/visa_models.dart';

class VisaEligibilityService {
  VisaEligibilityService({http.Client? httpClient, String? apiBaseUrl})
      : _http = httpClient ?? http.Client(),
        _apiBaseUrl = apiBaseUrl ?? 'https://api.can2027.thixcentral.com';

  final http.Client _http;
  final String _apiBaseUrl;

  static const String _hiveBoxName = 'afcon_visa';
  static const String _hiveOverridesKey = 'visa_overrides_v1';
  static const String _hiveHistoryKey = 'visa_history_v1';
  static const String _hiveCacheKey = 'visa_cache_v1';
  static const Duration _cacheTtl = Duration(hours: 6);

  Database? _db;

  // ═══════════════════════════════════════════════════════════════════════
  // 🔧 INITIALISATION DB
  // ═══════════════════════════════════════════════════════════════════════

  Future<Database> _database() async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), 'afcon_visa.db');
    _db = await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return _db!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE visa_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nationality TEXT NOT NULL,
        residence TEXT NOT NULL,
        purpose TEXT NOT NULL,
        stay_days INTEGER NOT NULL,
        has_passport INTEGER NOT NULL,
        summary TEXT NOT NULL,
        results_json TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE visa_overrides (
        destination TEXT NOT NULL,
        nationality TEXT NOT NULL,
        visa_type TEXT NOT NULL,
        eligible INTEGER NOT NULL,
        processing_time TEXT,
        cost TEXT,
        stay_limit_days INTEGER,
        required_docs TEXT,
        steps TEXT,
        official_url TEXT,
        warnings TEXT,
        updated_at INTEGER NOT NULL,
        PRIMARY KEY (destination, nationality)
      )
    ''');
    await db.execute('''
      CREATE TABLE assistance_requests (
        id TEXT PRIMARY KEY,
        nationality TEXT NOT NULL,
        email TEXT NOT NULL,
        phone TEXT NOT NULL,
        message TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending',
        response TEXT,
        created_at INTEGER NOT NULL,
        answered_at INTEGER
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_history_nationality ON visa_history(nationality)
    ''');
    await db.execute('''
      CREATE INDEX idx_assistance_status ON assistance_requests(status)
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE assistance_requests (
          id TEXT PRIMARY KEY,
          nationality TEXT NOT NULL,
          email TEXT NOT NULL,
          phone TEXT NOT NULL,
          message TEXT NOT NULL,
          status TEXT NOT NULL DEFAULT 'pending',
          response TEXT,
          created_at INTEGER NOT NULL,
          answered_at INTEGER
        )
      ''');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 🧠 VÉRIFICATION D'ÉLIGIBILITÉ
  // ═══════════════════════════════════════════════════════════════════════

  Future<VisaEligibilityResponse> check({
    required String nationality,
    required String residence,
    required String purpose,
    required int stayDays,
    required bool hasPassport,
  }) async {
    if (!hasPassport) {
      throw Exception('Passeport valide requis pour voyager.');
    }
    if (stayDays < 1 || stayDays > 365) {
      throw Exception('Durée de séjour invalide (1–365 jours).');
    }

    final results = <VisaResult>[];
    var eatvEligible = false;

    for (final dest in DestinationCountry.values) {
      final rule = await _resolveRule(
        destination: dest,
        nationality: nationality,
        residence: residence,
        stayDays: stayDays,
      );
      results.add(rule);
      if (dest == DestinationCountry.kenya && _isEATVEligible(nationality)) {
        eatvEligible = true;
      }
    }

    // Ajoute l'info EATV aux 3 résultats si éligible
    if (eatvEligible) {
      for (var i = 0; i < results.length; i++) {
        final r = results[i];
        results[i] = VisaResult(
          destination: r.destination,
          countryName: r.countryName,
          nationality: r.nationality,
          residence: r.residence,
          visaType: r.visaType,
          eligible: r.eligible,
          processingTime: r.processingTime,
          cost: r.cost,
          stayLimitDays: r.stayLimitDays,
          requiredDocuments: r.requiredDocuments,
          steps: r.steps,
          officialUrl: r.officialUrl,
          warnings: r.warnings,
          confidence: r.confidence,
          isEastAfricaVisa: true,
          groupVisaInfo:
              '💡 East Africa Tourist Visa (EATV) disponible : 100 USD → KE + TZ + UG + RW + BI',
        );
      }
    }

    final summary = _buildSummary(results, stayDays, eatvEligible);
    final response = VisaEligibilityResponse(
      summary: summary,
      results: results,
      checkedAt: DateTime.now(),
      eastAfricaVisaEligible: eatvEligible,
    );

    await _saveHistory(
      nationality: nationality,
      residence: residence,
      purpose: purpose,
      stayDays: stayDays,
      hasPassport: hasPassport,
      response: response,
    );

    return response;
  }

  bool _isEATVEligible(String nationality) {
    // EATV ouvert aux : USA, CA, EU, UK, CH, NO, IS, AU, NZ, JP, KR, IN, CN, ZA, BR, MX, AR, UA, RU, AE, etc.
    const eatvCountries = {
      'US', 'CA', 'GB', 'IE', 'FR', 'DE', 'IT', 'ES', 'PT', 'NL', 'BE', 'LU',
      'AT', 'CH', 'SE', 'NO', 'DK', 'FI', 'IS', 'PL', 'CZ', 'SK', 'HU', 'RO',
      'BG', 'HR', 'SI', 'EE', 'LV', 'LT', 'MT', 'CY', 'GR', 'AU', 'NZ', 'JP',
      'KR', 'SG', 'MY', 'TH', 'IN', 'CN', 'HK', 'TW', 'ZA', 'BR', 'MX', 'AR',
      'CL', 'CO', 'PE', 'AE', 'SA', 'QA', 'KW', 'BH', 'OM', 'UA', 'RU', 'IL',
      'TR', 'EG', 'MA', 'TN', 'DZ', 'NG', 'GH', 'SN', 'CI', 'CM',
    };
    return eatvCountries.contains(nationality);
  }

  Future<VisaResult> _resolveRule({
    required DestinationCountry destination,
    required String nationality,
    required String residence,
    required int stayDays,
  }) async {
    // 1) Override admin (DB SQLite)
    try {
      final db = await _database();
      final rows = await db.query(
        'visa_overrides',
        where: 'destination = ? AND nationality = ?',
        whereArgs: [destination.iso2, nationality],
      );
      if (rows.isNotEmpty) {
        return _fromOverrideRow(rows.first, destination, nationality, residence);
      }
    } catch (e) {
      dev.log('visa override read: $e', name: 'afcon.visa');
    }

    // 2) Cache Hive (valide TTL)
    try {
      final box = await _box();
      final cached = box.get(_cacheKeyFor(destination, nationality));
      if (cached is String) {
        final data = jsonDecode(cached) as Map<String, dynamic>;
        final ts = data['timestamp'] as int? ?? 0;
        if (DateTime.now().millisecondsSinceEpoch - ts < _cacheTtl.inMilliseconds) {
          return VisaResult.fromJson(data['payload'] as Map<String, dynamic>);
        }
      }
    } catch (e) {
      dev.log('visa cache read: $e', name: 'afcon.visa');
    }

    // 3) API backend
    try {
      final uri = Uri.parse('$_apiBaseUrl/visa/check')
          .replace(queryParameters: {
        'destination': destination.iso2,
        'nationality': nationality,
        'residence': residence,
        'stay_days': '$stayDays',
      });
      final resp = await _http.get(uri, headers: const {
        'Accept': 'application/json',
        'X-App': 'thix-central-afcon',
      });
      if (resp.statusCode == 200) {
        final payload = jsonDecode(resp.body) as Map<String, dynamic>;
        final result = VisaResult.fromJson(payload);
        await _cacheResult(destination, nationality, result);
        return result;
      }
    } catch (e) {
      dev.log('visa api fallback: $e', name: 'afcon.visa');
    }

    // 4) Règles locales (fallback ultime, fiable, offline-first)
    final result = _computeLocalRule(destination, nationality, residence, stayDays);
    await _cacheResult(destination, nationality, result);
    return result;
  }

  Future<void> _cacheResult(
      DestinationCountry dest, String nationality, VisaResult result) async {
    try {
      final box = await _box();
      await box.put(
        _cacheKeyFor(dest, nationality),
        jsonEncode({
          'timestamp': DateTime.now().millisecondsSinceEpoch,
          'payload': result.toJson(),
        }),
      );
    } catch (_) {}
  }

  VisaResult _fromOverrideRow(Map<String, dynamic> row,
      DestinationCountry dest, String nationality, String residence) {
    List<String> list(String? raw) {
      if (raw == null || raw.isEmpty) return const [];
      return (jsonDecode(raw) as List).cast<String>();
    }

    return VisaResult(
      destination: dest,
      countryName: dest.label,
      nationality: nationality,
      residence: residence,
      visaType: VisaType.parse(row['visa_type'] as String?),
      eligible: (row['eligible'] as int?) == 1,
      processingTime: (row['processing_time'] as String?) ?? '—',
      cost: (row['cost'] as String?) ?? '—',
      stayLimitDays: row['stay_limit_days'] as int?,
      requiredDocuments: list(row['required_docs'] as String?),
      steps: list(row['steps'] as String?),
      officialUrl: (row['official_url'] as String?) ?? '',
      warnings: list(row['warnings'] as String?),
      confidence: 1.0,
    );
  }

  /// Moteur de règles local — règles officielles CAF/États hôtes CAN 2027.
  VisaResult _computeLocalRule(DestinationCountry dest, String nationality,
      String residence, int stayDays) {
    final docs = <String>[
      'Passeport valide 6 mois après la date de retour',
      'Billet retour ou de continuation',
      'Preuve d\'hébergement ou réservation',
      'Billet de match CAN 2027 (si applicable)',
      'Preuve de moyens financiers (relevé bancaire)',
    ];
    final warnings = <String>[];
    final steps = <String>[];

    VisaType type;
    String cost;
    String processingTime;
    int? stayLimit;
    bool eligible = true;
    String url;
    double confidence = 0.85;

    // ─── KENYA ───
    if (dest == DestinationCountry.kenya) {
      url = 'https://www.etakenya.go.ke';
      if (CountryInfo.eastAfricaCommunity.contains(nationality)) {
        type = VisaType.visaFree;
        cost = 'Gratuit (EAC)';
        processingTime = 'Immédiat';
        stayLimit = 90;
      } else if (['US', 'CA', 'GB', 'AU', 'NZ', 'JP', 'SG', 'AE', 'ZA']
          .contains(nationality)) {
        type = VisaType.eta;
        cost = '~34 USD';
        processingTime = '3 jours ouvrés';
        stayLimit = 90;
        steps.addAll([
          'Créer un compte sur etakenya.go.ke',
          'Remplir le formulaire eTA (photo + justificatifs)',
          'Payer par carte (~34 USD)',
          'Recevoir l\'eTA par email sous 72 h',
        ]);
      } else {
        type = VisaType.evisa;
        cost = '~51 USD';
        processingTime = '5–7 jours ouvrés';
        stayLimit = 90;
        steps.addAll([
          'Créer un compte sur evisa.go.ke',
          'Télécharger photo passeport + photo d\'identité',
          'Payer en ligne (~51 USD pour entrée unique)',
          'Imprimer l\'eVisa approuvé',
        ]);
      }
    }
    // ─── TANZANIE ───
    else if (dest == DestinationCountry.tanzania) {
      url = 'https://visa.immigration.go.tz';
      if (CountryInfo.eastAfricaCommunity.contains(nationality)) {
        type = VisaType.visaFree;
        cost = 'Gratuit (EAC)';
        processingTime = 'Immédiat';
        stayLimit = 90;
      } else if (['US', 'CA', 'GB', 'AU', 'NZ', 'JP', 'AE', 'ZA']
          .contains(nationality)) {
        type = VisaType.visaOnArrival;
        cost = '~50 USD';
        processingTime = 'À l\'aéroport';
        stayLimit = 90;
        steps.addAll([
          'Préparer 50 USD en espèces (billets récents)',
          'Remplir le formulaire d\'arrivée',
          'Présenter passeport + billet + hébergement',
        ]);
        warnings.add('E-Visa recommandé pour éviter l\'attente à l\'aéroport');
      } else {
        type = VisaType.evisa;
        cost = '~50 USD (simple) · ~100 USD (multiple)';
        processingTime = '10–15 jours ouvrés';
        stayLimit = 90;
        steps.addAll([
          'Postuler sur visa.immigration.go.tz',
          'Télécharger les pièces requises',
          'Payer en ligne et attendre l\'approbation',
          'Imprimer le visa approuvé',
        ]);
      }
    }
    // ─── OUGANDA ───
    else {
      url = 'https://visas.immigration.go.ug';
      if (CountryInfo.eastAfricaCommunity.contains(nationality)) {
        type = VisaType.visaFree;
        cost = 'Gratuit (EAC)';
        processingTime = 'Immédiat';
        stayLimit = 90;
      } else if (['US', 'CA', 'GB', 'AU', 'NZ', 'JP', 'AE', 'ZA', 'EU']
          .contains(nationality)) {
        type = VisaType.evisa;
        cost = '~50 USD';
        processingTime = '3–5 jours ouvrés';
        stayLimit = 90;
        steps.addAll([
          'Postuler sur visas.immigration.go.ug',
          'Télécharger passeport + photo + billet',
          'Payer en ligne (~50 USD)',
          'Imprimer la lettre d\'autorisation',
        ]);
      } else {
        type = VisaType.evisa;
        cost = '~50 USD';
        processingTime = '5–7 jours ouvrés';
        stayLimit = 90;
        steps.addAll([
          'Postuler sur visas.immigration.go.ug',
          'Fournir les documents requis',
          'Payer en ligne',
          'Présenter l\'autorisation imprimée à l\'arrivée',
        ]);
      }
    }

    // Avertissements universels
    if (stayDays > (stayLimit ?? 999)) {
      eligible = false;
      warnings.add(
          'Durée demandée ($stayDays j) supérieure au séjour max autorisé (${stayLimit ?? 90} j).');
    }
    warnings.add('Informations indicatives — vérifiez toujours le site officiel.');
    warnings.add('Vaccination fièvre jaune obligatoire selon votre pays de résidence.');

    return VisaResult(
      destination: dest,
      countryName: dest.label,
      nationality: nationality,
      residence: residence,
      visaType: type,
      eligible: eligible,
      processingTime: processingTime,
      cost: cost,
      stayLimitDays: stayLimit,
      requiredDocuments: docs,
      steps: steps.isEmpty ? _defaultSteps(type) : steps,
      officialUrl: url,
      warnings: warnings,
      confidence: confidence,
    );
  }

  List<String> _defaultSteps(VisaType type) {
    switch (type) {
      case VisaType.visaFree:
        return [
          'Vérifier que le passeport est valide 6 mois',
          'Préparer le billet retour et les preuves d\'hébergement',
          'Présenter les documents à l\'arrivée',
        ];
      case VisaType.eta:
        return [
          'Postuler en ligne au moins 3 jours avant le départ',
          'Télécharger les documents requis',
          'Payer par carte bancaire',
          'Conserver l\'autorisation imprimée',
        ];
      case VisaType.evisa:
        return [
          'Créer un compte sur le portail officiel',
          'Remplir le formulaire en ligne',
          'Télécharger les pièces (photo, passeport)',
          'Payer en ligne et attendre l\'approbation',
          'Imprimer l\'e-Visa avant le départ',
        ];
      case VisaType.visaOnArrival:
        return [
          'Préparer les espèces nécessaires (devises acceptées)',
          'Apporter les documents requis',
          'Remplir le formulaire à l\'aéroport',
        ];
      case VisaType.embassy:
        return [
          'Contacter l\'ambassade du pays concerné',
          'Prendre rendez-vous pour dépôt de dossier',
          'Présenter les documents requis',
          'Attendre le traitement (2–4 semaines)',
        ];
      case VisaType.unknown:
        return [
          'Contacter l\'ambassade ou le consulat du pays',
          'Consulter le site officiel pour les dernières informations',
        ];
    }
  }

  String _buildSummary(List<VisaResult> results, int stayDays, bool eatv) {
    final allFree = results.every((r) => r.visaType == VisaType.visaFree);
    final allEligible = results.every((r) => r.eligible);
    final anyEvisa = results.any((r) => r.visaType == VisaType.evisa);

    if (!allEligible) {
      return '⚠️ Certains pays nécessitent un visa spécifique pour $stayDays jours de séjour. Consultez les détails.';
    }
    if (allFree) {
      return '✅ Aucun visa requis pour votre nationalité dans les 3 pays hôtes.';
    }
    if (eatv && anyEvisa) {
      return '💡 East Africa Tourist Visa recommandé : 1 visa pour les 3 pays + Rwanda + Burundi.';
    }
    if (anyEvisa) {
      return '📱 e-Visa requis pour au moins un pays. Postulez en ligne au moins 7 jours avant le départ.';
    }
    return '✅ Vous êtes éligible aux 3 pays hôtes. Vérifiez les documents requis.';
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 💾 HISTORIQUE
  // ═══════════════════════════════════════════════════════════════════════

  Future<void> _saveHistory({
    required String nationality,
    required String residence,
    required String purpose,
    required int stayDays,
    required bool hasPassport,
    required VisaEligibilityResponse response,
  }) async {
    try {
      final db = await _database();
      await db.insert('visa_history', {
        'nationality': nationality,
        'residence': residence,
        'purpose': purpose,
        'stay_days': stayDays,
        'has_passport': hasPassport ? 1 : 0,
        'summary': response.summary,
        'results_json': jsonEncode(response.toJson()),
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
      // Limite : 200 dernières recherches
      await db.rawDelete(
          'DELETE FROM visa_history WHERE id NOT IN '
          '(SELECT id FROM visa_history ORDER BY created_at DESC LIMIT 200)');
    } catch (e) {
      dev.log('save history: $e', name: 'afcon.visa');
    }
  }

  Future<List<Map<String, dynamic>>> getHistory() async {
    final db = await _database();
    return db.query(
      'visa_history',
      orderBy: 'created_at DESC',
      limit: 200,
    );
  }

  Future<void> clearHistory() async {
    final db = await _database();
    await db.delete('visa_history');
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 📨 ASSISTANCE (FCM → admin)
  // ═══════════════════════════════════════════════════════════════════════

  Future<void> submitAssistanceRequest({
    required String message,
    required String nationality,
    required String email,
    required String phone,
  }) async {
    if (message.trim().length < 10) {
      throw Exception('Message trop court (minimum 10 caractères).');
    }
    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(email)) {
      throw Exception('Email invalide.');
    }
    if (phone.replaceAll(RegExp(r'[^0-9]'), '').length < 8) {
      throw Exception('Numéro de téléphone invalide.');
    }

    final id = 'ar_${DateTime.now().millisecondsSinceEpoch}';
    final request = AssistanceRequest(
      id: id,
      message: message,
      nationality: nationality,
      email: email,
      phone: phone,
      createdAt: DateTime.now(),
      status: 'pending',
    );

    // 1) Sauvegarde locale
    try {
      final db = await _database();
      await db.insert('assistance_requests', {
        'id': request.id,
        'nationality': request.nationality,
        'email': request.email,
        'phone': request.phone,
        'message': request.message,
        'status': request.status,
        'response': request.response,
        'created_at': request.createdAt.millisecondsSinceEpoch,
        'answered_at': null,
      });
    } catch (e) {
      dev.log('assistance local: $e', name: 'afcon.visa');
    }

    // 2) Notification admin (FCM topic)
    try {
      if (Firebase.apps.isNotEmpty) {
        await FirebaseMessaging.instance.sendMessage(
          to: '/topics/afcon_assistance_admin',
          messageId: id,
          data: {
            'type': 'assistance_request',
            'id': id,
            'nationality': nationality,
            'email': email,
            'preview': message.length > 100
                ? '${message.substring(0, 100)}…'
                : message,
          },
        );
      }
    } catch (e) {
      dev.log('assistance fcm: $e', name: 'afcon.visa');
    }

    // 3) API backend (si dispo)
    try {
      final uri = Uri.parse('$_apiBaseUrl/assistance/request');
      await _http.post(
        uri,
        headers: const {
          'Content-Type': 'application/json',
          'X-App': 'thix-central-afcon',
        },
        body: jsonEncode(request.toJson()),
      );
    } catch (e) {
      dev.log('assistance api: $e', name: 'afcon.visa');
    }
  }

  Future<List<AssistanceRequest>> getAssistanceRequests({String? status}) async {
    final db = await _database();
    final where = status == null ? null : 'status = ?';
    final whereArgs = status == null ? null : [status];
    final rows = await db.query(
      'assistance_requests',
      where: where,
      whereArgs: whereArgs,
      orderBy: 'created_at DESC',
    );
    return rows.map((r) => AssistanceRequest.fromJson({
          'id': r['id'],
          'nationality': r['nationality'],
          'email': r['email'],
          'phone': r['phone'],
          'message': r['message'],
          'status': r['status'],
          'response': r['response'],
          'createdAt':
              DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int)
                  .toIso8601String(),
        })).toList();
  }

  Future<void> answerAssistance(String id, String response) async {
    final db = await _database();
    await db.update(
      'assistance_requests',
      {
        'status': 'answered',
        'response': response,
        'answered_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> closeAssistance(String id) async {
    final db = await _database();
    await db.update(
      'assistance_requests',
      {'status': 'closed'},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // ⚙️ ADMIN : overrides
  // ═══════════════════════════════════════════════════════════════════════

  Future<void> upsertOverride({
    required DestinationCountry destination,
    required String nationality,
    required VisaType visaType,
    required bool eligible,
    String? processingTime,
    String? cost,
    int? stayLimitDays,
    List<String> requiredDocs = const [],
    List<String> steps = const [],
    String? officialUrl,
    List<String> warnings = const [],
  }) async {
    final db = await _database();
    await db.insert(
      'visa_overrides',
      {
        'destination': destination.iso2,
        'nationality': nationality,
        'visa_type': visaType.name,
        'eligible': eligible ? 1 : 0,
        'processing_time': processingTime,
        'cost': cost,
        'stay_limit_days': stayLimitDays,
        'required_docs': jsonEncode(requiredDocs),
        'steps': jsonEncode(steps),
        'official_url': officialUrl,
        'warnings': jsonEncode(warnings),
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    // Invalide le cache Hive correspondant
    try {
      final box = await _box();
      await box.delete(_cacheKeyFor(destination, nationality));
    } catch (_) {}
  }

  Future<void> deleteOverride(
      DestinationCountry destination, String nationality) async {
    final db = await _database();
    await db.delete(
      'visa_overrides',
      where: 'destination = ? AND nationality = ?',
      whereArgs: [destination.iso2, nationality],
    );
    try {
      final box = await _box();
      await box.delete(_cacheKeyFor(destination, nationality));
    } catch (_) {}
  }

  Future<List<Map<String, dynamic>>> listOverrides() async {
    final db = await _database();
    return db.query('visa_overrides', orderBy: 'updated_at DESC');
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 🧰 HELPERS
  // ═══════════════════════════════════════════════════════════════════════

  Future<Box<String>> _box() async {
    if (Hive.isBoxOpen(_hiveBoxName)) return Hive.box<String>(_hiveBoxName);
    return Hive.openBox<String>(_hiveBoxName);
  }

  String _cacheKeyFor(DestinationCountry dest, String nationality) =>
      'rule:${dest.iso2}:$nationality';

  void dispose() {
    _http.close();
    _db?.close();
  }
}
