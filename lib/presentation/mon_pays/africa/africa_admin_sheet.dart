// lib/presentation/mon_pays/africa/africa_admin_sheet.dart
//
// Administration Africa Découverte / THIX HUB.
// Publication directe dans public.africa_content via Supabase.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'africa_core.dart';

const Color _kNavy = Color(0xFF062A5E);
const Color _kNavy2 = Color(0xFF0A3D91);
const Color _kGold = Color(0xFFF2B705);
const Color _kBg = Color(0xFFF4F7FC);
const Color _kBorder = Color(0xFFE6ECF5);
const Color _kMuted = Color(0xFF64748B);

class _MetaField {
  final String key;
  final String label;
  final IconData icon;
  final TextInputType keyboardType;
  final int maxLines;

  const _MetaField(
    this.key,
    this.label,
    this.icon, {
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
  });
}

const Map<String, List<_MetaField>> _kMetaFields = {
  'hero': [
    _MetaField('cta_label', 'Texte du bouton', Icons.touch_app_rounded),
    _MetaField('source_url', 'Lien source', Icons.link_rounded),
  ],
  'profile': [
    _MetaField('population', 'Population', Icons.groups_rounded),
    _MetaField('languages', 'Langues', Icons.translate_rounded),
    _MetaField('area', 'Superficie', Icons.square_foot_rounded),
    _MetaField('currency', 'Monnaie', Icons.payments_rounded),
    _MetaField('dial_code', 'Indicatif téléphonique', Icons.phone_rounded),
    _MetaField('timezone', 'Fuseau horaire', Icons.schedule_rounded),
    _MetaField('motto', 'Devise du pays', Icons.format_quote_rounded),
    _MetaField(
      'emblem_url',
      'URL emblème / armoiries',
      Icons.shield_rounded,
      keyboardType: TextInputType.url,
    ),
    _MetaField(
      'driving_side',
      'Conduite à gauche ou à droite',
      Icons.directions_car_rounded,
    ),
    _MetaField(
      'plug_type',
      'Type de prise électrique',
      Icons.electrical_services_rounded,
    ),
    _MetaField(
      'emergency_numbers',
      'Numéros d’urgence',
      Icons.emergency_rounded,
      maxLines: 2,
    ),
    _MetaField('primary_color', 'Couleur principale #RRGGBB', Icons.palette_rounded),
    _MetaField('secondary_color', 'Couleur secondaire #RRGGBB', Icons.palette_rounded),
    _MetaField('accent_color', 'Couleur accent #RRGGBB', Icons.palette_rounded),
  ],
  'authority': [
    _MetaField('role', 'Fonction', Icons.work_rounded),
    _MetaField('mandate', 'Mandat', Icons.date_range_rounded),
    _MetaField('official_url', 'Site officiel', Icons.link_rounded),
  ],
  'news': [
    _MetaField('source_name', 'Nom de la source', Icons.newspaper_rounded),
    _MetaField('source_url', 'Lien de la source', Icons.link_rounded),
    _MetaField('published_label', 'Date affichée', Icons.schedule_rounded),
  ],
  'province': [
    _MetaField('capital', 'Chef-lieu', Icons.location_city_rounded),
    _MetaField('population', 'Population', Icons.groups_rounded),
    _MetaField('governor', 'Gouverneur / responsable', Icons.person_rounded),
  ],
  'citizen': [
    _MetaField('role', 'Domaine / rôle', Icons.work_rounded),
    _MetaField('birth', 'Naissance', Icons.cake_rounded),
    _MetaField('nationality', 'Nationalité', Icons.flag_rounded),
  ],
  'historical': [
    _MetaField('role', 'Rôle historique', Icons.history_edu_rounded),
    _MetaField('birth', 'Naissance', Icons.cake_rounded),
    _MetaField('death', 'Décès', Icons.event_rounded),
    _MetaField('nationality', 'Nationalité', Icons.flag_rounded),
  ],
  'figure': [
    _MetaField('role', 'Domaine / rôle', Icons.star_rounded),
    _MetaField('birth', 'Naissance', Icons.cake_rounded),
    _MetaField('nationality', 'Nationalité', Icons.flag_rounded),
  ],
  'artist': [
    _MetaField('role', 'Art / style', Icons.palette_rounded),
    _MetaField('birth', 'Naissance', Icons.cake_rounded),
    _MetaField('nationality', 'Nationalité', Icons.flag_rounded),
    _MetaField('official_url', 'Site officiel', Icons.link_rounded),
  ],
  'moment': [
    _MetaField('date_label', 'Date affichée', Icons.event_rounded),
    _MetaField('location', 'Lieu', Icons.place_rounded),
    _MetaField('competition', 'Compétition / contexte', Icons.emoji_events_rounded),
  ],
  'video': [
    _MetaField('duration', 'Durée affichée', Icons.schedule_rounded),
    _MetaField('source_name', 'Nom de la source', Icons.movie_rounded),
    _MetaField('source_url', 'Lien de la source', Icons.link_rounded),
  ],
  'wonder': [
    _MetaField('location', 'Localisation', Icons.place_rounded),
    _MetaField('best_period', 'Meilleure période', Icons.calendar_month_rounded),
    _MetaField('official_url', 'Site officiel', Icons.link_rounded),
  ],
  'culture': [
    _MetaField('region_origin', 'Région d’origine', Icons.map_rounded),
    _MetaField('greeting', 'Salutation', Icons.record_voice_over_rounded),
    _MetaField('translation', 'Traduction', Icons.translate_rounded),
  ],
  'people': [
    _MetaField('region_origin', 'Région d’origine', Icons.map_rounded),
    _MetaField('languages', 'Langues', Icons.translate_rounded),
    _MetaField('population', 'Population estimée', Icons.groups_rounded),
  ],
  'language': [
    _MetaField('speakers', 'Nombre de locuteurs', Icons.groups_rounded),
    _MetaField('greeting', 'Salutation', Icons.record_voice_over_rounded),
    _MetaField('translation', 'Traduction', Icons.translate_rounded),
  ],
  'event': [
    _MetaField('start_date', 'Date de début', Icons.event_rounded),
    _MetaField('end_date', 'Date de fin', Icons.event_available_rounded),
    _MetaField('city', 'Ville', Icons.location_city_rounded),
    _MetaField('venue', 'Lieu', Icons.place_rounded),
    _MetaField('organizer', 'Organisateur', Icons.groups_rounded),
    _MetaField('registration_url', 'Lien d’inscription', Icons.link_rounded),
  ],
  'festival': [
    _MetaField('start_date', 'Date de début', Icons.event_rounded),
    _MetaField('end_date', 'Date de fin', Icons.event_available_rounded),
    _MetaField('city', 'Ville', Icons.location_city_rounded),
    _MetaField('venue', 'Lieu', Icons.place_rounded),
    _MetaField('organizer', 'Organisateur', Icons.groups_rounded),
    _MetaField('registration_url', 'Lien officiel', Icons.link_rounded),
  ],
  'opportunity': [
    _MetaField('organization', 'Organisation', Icons.business_rounded),
    _MetaField('location', 'Lieu / télétravail', Icons.place_rounded),
    _MetaField('contract_type', 'Type de contrat', Icons.description_rounded),
    _MetaField('deadline', 'Date limite', Icons.schedule_rounded),
    _MetaField('application_url', 'Lien de candidature', Icons.link_rounded),
  ],
  'scholarship': [
    _MetaField('organization', 'Organisation', Icons.school_rounded),
    _MetaField('level', 'Niveau concerné', Icons.grade_rounded),
    _MetaField('amount', 'Montant / avantages', Icons.payments_rounded),
    _MetaField('deadline', 'Date limite', Icons.schedule_rounded),
    _MetaField('application_url', 'Lien de candidature', Icons.link_rounded),
  ],
  'business': [
    _MetaField('sector', 'Secteur', Icons.category_rounded),
    _MetaField('city', 'Ville', Icons.location_city_rounded),
    _MetaField('address', 'Adresse', Icons.place_rounded),
    _MetaField('phone', 'Téléphone', Icons.phone_rounded),
    _MetaField('email', 'Email', Icons.email_rounded),
    _MetaField('website', 'Site web', Icons.language_rounded),
    _MetaField('verified_label', 'Mention de vérification', Icons.verified_rounded),
  ],
  'embassy': [
    _MetaField(
      'represented_country',
      'Pays représenté',
      Icons.flag_rounded,
    ),
    _MetaField('address', 'Adresse complète', Icons.place_rounded, maxLines: 2),
    _MetaField('phone', 'Téléphone', Icons.phone_rounded),
    _MetaField('email', 'Email', Icons.email_rounded),
    _MetaField('website', 'Site officiel', Icons.language_rounded),
    _MetaField('opening_hours', 'Horaires', Icons.schedule_rounded),
  ],
  'visa': [
    _MetaField('official_url', 'Site officiel visa', Icons.link_rounded),
    _MetaField('processing_time', 'Délai indicatif', Icons.schedule_rounded),
    _MetaField('fee', 'Frais indicatifs', Icons.payments_rounded),
    _MetaField('validity', 'Validité / séjour', Icons.date_range_rounded),
    _MetaField(
      'application_center',
      'Centre de demande',
      Icons.apartment_rounded,
    ),
  ],
  'university': [
    _MetaField('city', 'Ville', Icons.location_city_rounded),
    _MetaField('address', 'Adresse', Icons.place_rounded, maxLines: 2),
    _MetaField('phone', 'Téléphone', Icons.phone_rounded),
    _MetaField('email', 'Email', Icons.email_rounded),
    _MetaField('website', 'Site officiel', Icons.language_rounded),
    _MetaField('programs', 'Filières principales', Icons.school_rounded, maxLines: 2),
  ],
  'hospital': [
    _MetaField('city', 'Ville', Icons.location_city_rounded),
    _MetaField('address', 'Adresse', Icons.place_rounded, maxLines: 2),
    _MetaField('phone', 'Téléphone', Icons.phone_rounded),
    _MetaField('email', 'Email', Icons.email_rounded),
    _MetaField('website', 'Site officiel', Icons.language_rounded),
    _MetaField('services', 'Services', Icons.medical_services_rounded, maxLines: 2),
  ],
  'recipe': [
    _MetaField('origin', 'Origine', Icons.place_rounded),
    _MetaField('ingredients', 'Ingrédients', Icons.shopping_basket_rounded, maxLines: 3),
    _MetaField('preparation_time', 'Temps de préparation', Icons.schedule_rounded),
  ],
  'language_lesson': [
    _MetaField('language', 'Langue', Icons.translate_rounded),
    _MetaField('level', 'Niveau', Icons.grade_rounded),
    _MetaField('phrase', 'Phrase à apprendre', Icons.record_voice_over_rounded),
    _MetaField('translation', 'Traduction', Icons.translate_rounded),
    _MetaField('pronunciation', 'Prononciation', Icons.hearing_rounded),
    _MetaField('audio_url', 'URL audio', Icons.audiotrack_rounded),
  ],
  'proverb': [
    _MetaField('language', 'Langue', Icons.translate_rounded),
    _MetaField('translation', 'Traduction', Icons.translate_rounded, maxLines: 2),
    _MetaField('meaning', 'Signification', Icons.lightbulb_rounded, maxLines: 3),
  ],
  'transport': [
    _MetaField('provider', 'Compagnie / prestataire', Icons.business_rounded),
    _MetaField('departure', 'Départ', Icons.flight_takeoff_rounded),
    _MetaField('arrival', 'Arrivée', Icons.flight_land_rounded),
    _MetaField('schedule', 'Horaires', Icons.schedule_rounded),
    _MetaField('price_label', 'Prix indicatif', Icons.payments_rounded),
    _MetaField('booking_url', 'Lien officiel', Icons.link_rounded),
  ],
  'emergency': [
    _MetaField('service_type', 'Type de service', Icons.emergency_rounded),
    _MetaField('phone', 'Numéro d’urgence', Icons.phone_rounded),
    _MetaField('address', 'Adresse', Icons.place_rounded, maxLines: 2),
    _MetaField('opening_hours', 'Disponibilité', Icons.schedule_rounded),
  ],
  'investment': [
    _MetaField('organization', 'Porteur du projet', Icons.business_rounded),
    _MetaField('sector', 'Secteur', Icons.category_rounded),
    _MetaField('location', 'Localisation', Icons.place_rounded),
    _MetaField('amount', 'Montant recherché', Icons.payments_rounded),
    _MetaField('deadline', 'Date limite', Icons.schedule_rounded),
    _MetaField('contact_url', 'Lien de contact', Icons.link_rounded),
  ],
};

class AdminSheet extends ConsumerStatefulWidget {
  final String initialKind;
  final String? initialCountry;

  const AdminSheet({
    super.key,
    required this.initialKind,
    required this.initialCountry,
  });

  @override
  ConsumerState<AdminSheet> createState() => _AdminSheetState();
}

class _AdminSheetState extends ConsumerState<AdminSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _titleController =
      TextEditingController();
  final TextEditingController _subtitleController =
      TextEditingController();
  final TextEditingController _bodyController =
      TextEditingController();
  final TextEditingController _tagController =
      TextEditingController();
  final TextEditingController _imageController =
      TextEditingController();
  final TextEditingController _thumbnailController =
      TextEditingController();
  final TextEditingController _videoController =
      TextEditingController();
  final TextEditingController _photosController =
      TextEditingController();

  final Map<String, TextEditingController> _metaControllers = {};

  late String _kind;
  String? _countryCode;
  bool _isPublished = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _kind = widget.initialKind;
    _countryCode = widget.initialCountry;

    final keys = <String>{};
    for (final fields in _kMetaFields.values) {
      for (final field in fields) {
        keys.add(field.key);
      }
    }
    for (final key in keys) {
      _metaControllers[key] = TextEditingController();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    _bodyController.dispose();
    _tagController.dispose();
    _imageController.dispose();
    _thumbnailController.dispose();
    _videoController.dispose();
    _photosController.dispose();
    for (final controller in _metaControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _clean(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  bool _isValidUrl(String? value) {
    if (value == null) return true;
    final uri = Uri.tryParse(value);
    return uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http');
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final def = kindDefFor(_kind);
    if (def.countryRequired && _countryCode == null) {
      _showMessage('Choisissez le pays concerné.');
      return;
    }

    final imageUrl = _clean(_imageController);
    final thumbnailUrl =
        _clean(_thumbnailController) ?? imageUrl;
    final videoUrl = _clean(_videoController);

    if (!_isValidUrl(imageUrl) ||
        !_isValidUrl(thumbnailUrl) ||
        !_isValidUrl(videoUrl)) {
      _showMessage('Vérifiez les URL image, miniature et vidéo.');
      return;
    }

    final metadata = <String, dynamic>{};
    for (final field in _kMetaFields[_kind] ?? const <_MetaField>[]) {
      final controller = _metaControllers[field.key];
      final value = controller == null ? null : _clean(controller);
      if (value != null) {
        metadata[field.key] = value;
      }
    }

    final photos = _photosController.text
        .split(RegExp(r'[,\n]'))
        .map((value) => value.trim())
        .where((value) => value.startsWith('http'))
        .toList();

    final client = Supabase.instance.client;
    final user = client.auth.currentUser;

    final payload = <String, dynamic>{
      'kind': _kind,
      'country_code': _countryCode,
      'title': _titleController.text.trim(),
      'subtitle': _clean(_subtitleController),
      'body': _clean(_bodyController),
      'tag': _clean(_tagController),
      'image_url': imageUrl,
      'thumbnail_url': thumbnailUrl,
      'video_url': videoUrl,
      'photos': photos,
      'metadata': metadata,
      'is_published': _isPublished,
      'created_by': user?.id,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    setState(() => _saving = true);
    try {
      if (_kind == 'profile' && _countryCode != null) {
        final existing = await client
            .from('africa_content')
            .select('id')
            .eq('kind', 'profile')
            .eq('country_code', _countryCode!)
            .maybeSingle();

        if (existing != null) {
          await client
              .from('africa_content')
              .update(payload)
              .eq('id', existing['id']);
        } else {
          await client.from('africa_content').insert(payload);
        }
      } else {
        await client.from('africa_content').insert(payload);
      }

      ref.invalidate(africaContentProvider);
      if (!mounted) return;
      _showMessage('Contenu publié avec succès.');
      Navigator.pop(context, true);
    } on PostgrestException catch (error) {
      if (mounted) {
        _showMessage('Erreur Supabase : ${error.message}');
      }
    } catch (error) {
      if (mounted) {
        _showMessage('Erreur : $error');
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _kNavy,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height * 0.94;
    final imageUrl = _imageController.text.trim();
    final metaFields = _kMetaFields[_kind] ?? const <_MetaField>[];

    return Container(
      height: height,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(26),
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: _kBorder,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Administration Africa',
                        style: TextStyle(
                          color: _kNavy,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Publier un contenu réel, lié à la base de données.',
                        style: TextStyle(
                          color: _kMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                  color: _kNavy,
                ),
              ],
            ),
          ),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  DropdownButtonFormField<String>(
                    value: _kind,
                    isExpanded: true,
                    decoration: _decoration(
                      label: 'Type de contenu',
                      icon: Icons.category_rounded,
                    ),
                    items: kAfricaKinds
                        .map(
                          (def) => DropdownMenuItem<String>(
                            value: def.kind,
                            child: Row(
                              children: [
                                Icon(def.icon, size: 19, color: _kNavy2),
                                const SizedBox(width: 10),
                                Text(def.label),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _kind = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    value: _countryCode,
                    isExpanded: true,
                    decoration: _decoration(
                      label: 'Pays concerné',
                      icon: Icons.flag_rounded,
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('🌍 Panafricain / Tous les pays'),
                      ),
                      ...kCountries.map(
                        (country) => DropdownMenuItem<String?>(
                          value: country.code,
                          child: Text(
                            '${country.flag} ${country.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => _countryCode = value);
                    },
                  ),
                  const SizedBox(height: 18),
                  _sectionLabel('Contenu principal'),
                  _field(
                    controller: _titleController,
                    label: 'Titre *',
                    icon: Icons.title_rounded,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Le titre est obligatoire.';
                      }
                      return null;
                    },
                  ),
                  _field(
                    controller: _subtitleController,
                    label: 'Sous-titre',
                    icon: Icons.short_text_rounded,
                    maxLines: 2,
                  ),
                  _field(
                    controller: _bodyController,
                    label: 'Texte complet',
                    icon: Icons.article_rounded,
                    maxLines: 6,
                  ),
                  _field(
                    controller: _tagController,
                    label: 'Tag affiché, ex. CAN, CULTURE, BUSINESS',
                    icon: Icons.sell_rounded,
                  ),
                  const SizedBox(height: 8),
                  _sectionLabel('Médias'),
                  _field(
                    controller: _imageController,
                    label: 'URL image principale',
                    icon: Icons.image_rounded,
                    keyboardType: TextInputType.url,
                    onChanged: (_) => setState(() {}),
                  ),
                  if (imageUrl.startsWith('http')) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: CachedNetworkImage(
                        imageUrl: imageUrl,
                        height: 170,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(
                          height: 170,
                          color: _kBg,
                          alignment: Alignment.center,
                          child: const CircularProgressIndicator(),
                        ),
                        errorWidget: (_, __, ___) => Container(
                          height: 110,
                          color: _kBg,
                          alignment: Alignment.center,
                          child: const Text(
                            'Image impossible à charger.',
                            style: TextStyle(color: _kMuted),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  _field(
                    controller: _thumbnailController,
                    label: 'URL miniature, optionnel',
                    icon: Icons.photo_size_select_small_rounded,
                    keyboardType: TextInputType.url,
                  ),
                  _field(
                    controller: _videoController,
                    label: 'URL vidéo, optionnel',
                    icon: Icons.play_circle_rounded,
                    keyboardType: TextInputType.url,
                  ),
                  _field(
                    controller: _photosController,
                    label: 'Autres photos, URL séparées par virgule',
                    icon: Icons.photo_library_rounded,
                    keyboardType: TextInputType.url,
                    maxLines: 3,
                  ),
                  if (metaFields.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _sectionLabel(
                      'Informations : ${kindDefFor(_kind).label}',
                    ),
                    for (final field in metaFields)
                      _field(
                        controller: _metaControllers[field.key]!,
                        label: field.label,
                        icon: field.icon,
                        keyboardType: field.keyboardType,
                        maxLines: field.maxLines,
                      ),
                  ],
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: _kBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _kBorder),
                    ),
                    child: SwitchListTile(
                      value: _isPublished,
                      onChanged: (value) {
                        setState(() => _isPublished = value);
                      },
                      activeColor: _kNavy2,
                      title: const Text(
                        'Publier immédiatement',
                        style: TextStyle(
                          color: _kNavy,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      subtitle: const Text(
                        'Désactivez pour enregistrer en brouillon.',
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.publish_rounded),
                      label: Text(
                        _saving
                            ? 'Publication en cours...'
                            : _kind == 'profile'
                                ? 'Enregistrer le profil du pays'
                                : 'Publier dans Africa',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kNavy,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Pour un profil de pays, l’enregistrement met à jour '
                    'le profil existant au lieu de créer un doublon.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _kMuted, fontSize: 11.5),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: 3,
                    width: 54,
                    margin: const EdgeInsets.symmetric(
                      horizontal: 120,
                    ),
                    decoration: BoxDecoration(
                      color: _kGold,
                      borderRadius: BorderRadius.circular(999),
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

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          color: _kNavy,
          fontSize: 11,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.7,
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
    ValueChanged<String>? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        validator: validator,
        onChanged: onChanged,
        decoration: _decoration(label: label, icon: icon),
      ),
    );
  }

  InputDecoration _decoration({
    required String label,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: _kNavy2),
      alignLabelWithHint: true,
      filled: true,
      fillColor: _kBg,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _kBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _kBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: _kNavy2,
          width: 1.5,
        ),
      ),
    );
  }
}
