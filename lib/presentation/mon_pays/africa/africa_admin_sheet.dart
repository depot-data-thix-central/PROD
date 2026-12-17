// lib/presentation/mon_pays/africa/africa_admin_sheet.dart
//
// AFRICA DÉCOUVERTE — Espace admin : publier / supprimer tous les éléments
// (bannières, profil pays, autorités, actualités, provinces, citoyens,
// figures historiques, temps forts, vidéos, merveilles, cultures, langues,
// peuples, figures).

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:thix_id/core/theme/thix_design_policy.dart';
import 'package:thix_id/services/storage_service.dart';
import 'africa_core.dart';

class AdminKind {
  final String key;
  final String label;
  final IconData icon;
  const AdminKind(this.key, this.label, this.icon);
}

const List<AdminKind> kAdminKinds = [
  AdminKind('hero', 'Bannière', Icons.view_carousel_rounded),
  AdminKind('profile', 'Profil pays', Icons.flag_rounded),
  AdminKind('authority', 'Autorité', Icons.account_balance_rounded),
  AdminKind('news', 'Actualité', Icons.newspaper_rounded),
  AdminKind('province', 'Province', Icons.map_rounded),
  AdminKind('citizen', 'Citoyen', Icons.emoji_events_rounded),
  AdminKind('historical', 'Hist. figure', Icons.history_edu_rounded),
  AdminKind('moment', 'Temps fort', Icons.bolt_rounded),
  AdminKind('video', 'Vidéo', Icons.play_circle_fill_rounded),
  AdminKind('wonder', 'Merveille', Icons.landscape_rounded),
  AdminKind('culture', 'Culture', Icons.palette_rounded),
  AdminKind('language', 'Langue', Icons.translate_rounded),
  AdminKind('people', 'Peuple', Icons.diversity_3_rounded),
  AdminKind('figure', 'Figure', Icons.person_rounded),
];

const Set<String> _countryScoped = {
  'profile', 'authority', 'news', 'province', 'citizen', 'historical',
};
const Set<String> _noTag = {'profile', 'figure', 'language', 'citizen', 'historical'};
const Set<String> _withVideo = {'hero', 'moment', 'video', 'wonder', 'culture', 'people', 'news'};
const Set<String> _withLocation = {'wonder', 'people', 'video'};

const Map<String, String> _titleLabel = {
  'hero': 'Titre de la bannière',
  'profile': 'Nom du pays (affiché)',
  'authority': 'Nom',
  'news': "Titre de l'article",
  'province': 'Nom de la province',
  'citizen': 'Nom complet',
  'historical': 'Nom',
  'moment': 'Titre',
  'video': 'Titre de la vidéo',
  'wonder': 'Nom de la merveille',
  'culture': 'Titre',
  'language': 'Langue / Famille',
  'people': 'Peuple / Ethnie',
  'figure': 'Nom',
};

const Map<String, String> _subLabel = {
  'hero': 'Sous-titre',
  'profile': 'Devise nationale',
  'authority': 'Fonction (ex : Première Ministre)',
  'news': 'Résumé court',
  'province': 'Capitale / chef-lieu',
  'citizen': 'Domaine (ex : Musique & Culture)',
  'historical': 'Période (ex : 1960 - 1961)',
  'moment': 'Sous-titre',
  'video': 'Sous-titre / durée',
  'wonder': 'Pays / localisation',
  'culture': 'Sous-titre',
  'language': 'Région / locuteurs',
  'people': 'Zone géographique',
  'figure': 'Rôle / fonction',
};

const Map<String, String> _bodyLabel = {
  'profile': 'Présentation du pays',
  'authority': 'Biographie',
  'news': "Contenu de l'article",
  'province': 'Description',
  'citizen': 'Parcours',
  'historical': 'Biographie',
  'moment': 'Détails',
  'video': 'Résumé de la vidéo',
  'wonder': 'Description du site',
  'culture': 'Description',
  'language': 'Description / exemples',
  'people': 'Présentation culturelle',
  'figure': 'Biographie',
};

class AdminSheet extends ConsumerStatefulWidget {
  final String initialKind;
  final String? initialCountry;
  const AdminSheet({super.key, required this.initialKind, this.initialCountry});

  @override
  ConsumerState<AdminSheet> createState() => _AdminSheetState();
}

class _PickedMedia {
  final Uint8List bytes;
  final String name;
  _PickedMedia(this.bytes, this.name);
}

class _AdminSheetState extends ConsumerState<AdminSheet> {
  late String _kind;
  String? _country;

  final _title = TextEditingController();
  final _subtitle = TextEditingController();
  final _tag = TextEditingController();
  final _body = TextEditingController();
  final _location = TextEditingController();
  final _videoUrl = TextEditingController();
  final _order = TextEditingController(text: '0');
  final _primary = TextEditingController();
  final _accent = TextEditingController();

  final List<_PickedMedia> _gallery = [];
  Uint8List? _videoBytes;
  String? _videoName;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _kind = widget.initialKind;
    _country = widget.initialCountry;
  }

  @override
  void dispose() {
    for (final c in [_title, _subtitle, _tag, _body, _location, _videoUrl, _order, _primary, _accent]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _showTag => !_noTag.contains(_kind);
  bool get _showBody => _kind != 'hero';
  bool get _isDrcManaged =>
      _country == kDrcCode && (_kind == 'authority' || _kind == 'news' || _kind == 'province');

  String get _tagLabel {
    switch (_kind) {
      case 'authority':
        return 'Bandeau (ex : PRÉSIDENT DE LA RÉPUBLIQUE) — optionnel';
      case 'news':
        return 'Date affichée (ex : 13 DÉC. 2026) ou catégorie';
      case 'province':
        return 'Code (ex : NK)';
      default:
        return 'Étiquette (ex : SPORT, CULTURE, NATURE)';
    }
  }

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: ThixPolicy.surfaceSoft,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ThixPolicy.rSm),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      );

  String _mime(String name) {
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : 'jpg';
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      case 'mp4':
        return 'video/mp4';
      case 'webm':
        return 'video/webm';
      case 'mov':
        return 'video/quicktime';
      default:
        return 'image/jpeg';
    }
  }

  Future<void> _pickImages() async {
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
        allowMultiple: _kind != 'profile',
      );
      if (res == null) return;
      for (final f in res.files) {
        if (f.bytes == null) continue;
        if (f.bytes!.length > 12 * 1024 * 1024) {
          setState(() => _error = 'Image trop volumineuse : ${f.name} (max 12 Mo).');
          continue;
        }
        setState(() {
          if (_kind == 'profile') _gallery.clear();
          _gallery.add(_PickedMedia(f.bytes!, f.name));
          _error = null;
        });
      }
    } catch (e) {
      setState(() => _error = 'Sélection images impossible : $e');
    }
  }

  Future<void> _pickVideo() async {
    try {
      final res = await FilePicker.platform.pickFiles(type: FileType.video, withData: true);
      if (res == null || res.files.isEmpty) return;
      final f = res.files.first;
      if (f.bytes == null) return;
      if (f.bytes!.length > 60 * 1024 * 1024) {
        setState(() => _error = 'Vidéo trop volumineuse (max 60 Mo). Utilisez un lien YouTube/URL.');
        return;
      }
      setState(() {
        _videoBytes = f.bytes;
        _videoName = f.name;
        _error = null;
      });
    } catch (e) {
      setState(() => _error = 'Sélection vidéo impossible : $e');
    }
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) {
      setState(() => _error = '${_titleLabel[_kind] ?? 'Titre'} obligatoire.');
      return;
    }
    if (_countryScoped.contains(_kind) && _country == null) {
      setState(() => _error = 'Choisissez un pays pour ce type de contenu.');
      return;
    }
    if (_kind == 'profile') {
      if (_primary.text.trim().isNotEmpty && parseHex(_primary.text) == null) {
        setState(() => _error = 'Couleur principale invalide (format #RRGGBB).');
        return;
      }
      if (_accent.text.trim().isNotEmpty && parseHex(_accent.text) == null) {
        setState(() => _error = "Couleur d'accent invalide (format #RRGGBB).");
        return;
      }
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final uid = Supabase.instance.client.auth.currentUser?.id ?? 'admin';
      final stamp = DateTime.now().millisecondsSinceEpoch;

      final photos = <String>[];
      for (var i = 0; i < _gallery.length; i++) {
        final m = _gallery[i];
        final ext = m.name.contains('.') ? m.name.split('.').last.toLowerCase() : 'jpg';
        final url = await StorageService.instance
            .upload(
              bucket: kUploadBucket,
              path: 'africa/$uid/${stamp}_photo_$i.$ext',
              bytes: m.bytes,
              contentType: _mime(m.name),
            )
            .timeout(const Duration(seconds: 60));
        photos.add(url);
      }

      String? videoUrl;
      if (_videoBytes != null) {
        final ext = (_videoName ?? 'video.mp4').contains('.')
            ? _videoName!.split('.').last.toLowerCase()
            : 'mp4';
        videoUrl = await StorageService.instance
            .upload(
              bucket: kUploadBucket,
              path: 'africa/$uid/${stamp}_video.$ext',
              bytes: _videoBytes!,
              contentType: _mime(_videoName ?? 'video.mp4'),
            )
            .timeout(const Duration(seconds: 120));
      } else if (_videoUrl.text.trim().isNotEmpty) {
        videoUrl = _videoUrl.text.trim();
      }

      String? clean(String v) => v.trim().isEmpty ? null : v.trim();

      String mediaType = 'image';
      if (videoUrl != null && photos.isNotEmpty) {
        mediaType = 'mixed';
      } else if (videoUrl != null) {
        mediaType = 'video';
      } else if (photos.length > 1) {
        mediaType = 'gallery';
      }

      await Supabase.instance.client.from('africa_content').insert({
        'kind': _kind,
        'country_code': _country,
        'title': _title.text.trim(),
        'subtitle': clean(_subtitle.text),
        'tag': _showTag ? clean(_tag.text) : null,
        'body': _showBody ? clean(_body.text) : null,
        'image_url': photos.isNotEmpty ? photos.first : null,
        'video_url': videoUrl,
        'media_type': mediaType,
        'media_urls': photos.length > 1 ? photos.sublist(1) : <String>[],
        'metadata': {
          if (_location.text.trim().isNotEmpty) 'location': _location.text.trim(),
          if (_kind == 'profile' && _primary.text.trim().isNotEmpty) 'primary': _primary.text.trim(),
          if (_kind == 'profile' && _accent.text.trim().isNotEmpty) 'accent': _accent.text.trim(),
        },
        'is_active': true,
        'sort_order': int.tryParse(_order.text.trim()) ?? 0,
      });

      ref.invalidate(africaContentProvider);

      if (!mounted) return;
      for (final c in [_title, _subtitle, _tag, _body, _location, _videoUrl, _primary, _accent]) {
        c.clear();
      }
      _order.text = '0';
      setState(() {
        _gallery.clear();
        _videoBytes = null;
        _videoName = null;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Publié ✓'), backgroundColor: Af.green),
      );
    } catch (e) {
      debugPrint('[AfricaAdmin] save error: $e');
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Échec : ${e.toString().replaceAll('\n', ' ')}';
        });
      }
    }
  }

  Future<void> _delete(AfricaItem it) async {
    try {
      await Supabase.instance.client.from('africa_content').delete().eq('id', it.id);
      ref.invalidate(africaContentProvider);
    } catch (e) {
      if (mounted) setState(() => _error = 'Suppression impossible : $e');
    }
  }

  Widget _kindChip(AdminKind k) {
    final sel = _kind == k.key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: () => setState(() => _kind = k.key),
        borderRadius: BorderRadius.circular(ThixPolicy.rSm),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: sel ? Af.green : ThixPolicy.surfaceSoft,
            borderRadius: BorderRadius.circular(ThixPolicy.rSm),
            border: Border.all(color: sel ? Af.green : ThixPolicy.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(k.icon, size: 16, color: sel ? Colors.white : ThixPolicy.inkDeep),
              const SizedBox(width: 6),
              Text(
                k.label,
                style: ThixPolicy.microStyle.copyWith(
                  color: sel ? Colors.white : ThixPolicy.inkDeep,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(africaContentProvider).valueOrNull ?? const <AfricaItem>[];
    final existing = all.where((i) {
      if (i.kind != _kind) return false;
      if (_country == null) return true;
      return i.countryCode == _country;
    }).toList();

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.94),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: ThixPolicy.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: ThixPolicy.border, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(Icons.admin_panel_settings_rounded, color: Af.red, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Espace admin — Africa Découverte',
                      style: ThixPolicy.titleStyle.copyWith(fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: kAdminKinds.map(_kindChip).toList(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                value: _country,
                isExpanded: true,
                decoration: _dec(_countryScoped.contains(_kind) ? 'Pays (obligatoire)' : 'Destination'),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('🌍  Toute l’Afrique')),
                  for (final c in kCountries)
                    DropdownMenuItem<String?>(value: c.code, child: Text('${c.flag}  ${c.name}')),
                ],
                onChanged: (v) => setState(() => _country = v),
              ),
              if (_isDrcManaged) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Af.gold.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(ThixPolicy.rSm),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pour la RD Congo, ce contenu se gère dans l’espace admin RDC existant.',
                        style: ThixPolicy.captionStyle.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: () {
                          final router = GoRouter.of(context);
                          final route = _kind == 'authority'
                              ? '/mon-pays/admin/authorities'
                              : _kind == 'news'
                                  ? '/mon-pays/admin/articles'
                                  : '/mon-pays/admin/provinces';
                          Navigator.pop(context);
                          router.push(route);
                        },
                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                        label: const Text('Ouvrir l’espace admin RDC'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Af.green,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              TextField(controller: _title, decoration: _dec(_titleLabel[_kind] ?? 'Titre')),
              const SizedBox(height: 10),
              TextField(controller: _subtitle, decoration: _dec(_subLabel[_kind] ?? 'Sous-titre')),
              if (_withLocation.contains(_kind)) ...[
                const SizedBox(height: 10),
                TextField(controller: _location, decoration: _dec('Lieu / Source (optionnel)')),
              ],
              if (_showTag) ...[
                const SizedBox(height: 10),
                TextField(controller: _tag, decoration: _dec(_tagLabel)),
              ],
              if (_kind == 'profile') ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _primary, decoration: _dec('Couleur principale #RRGGBB'))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: _accent, decoration: _dec("Couleur d'accent #RRGGBB"))),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Vide = couleurs du drapeau par défaut. L’image ajoutée ci-dessous devient l’emblème du pays.',
                  style: ThixPolicy.microStyle,
                ),
              ],
              if (_showBody) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _body,
                  minLines: 3,
                  maxLines: 6,
                  decoration: _dec(_bodyLabel[_kind] ?? 'Détails'),
                ),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: _order,
                keyboardType: TextInputType.number,
                decoration: _dec("Ordre d'affichage (0 = en premier)"),
              ),
              const SizedBox(height: 14),
              Text(
                _kind == 'profile' ? 'Emblème / armoiries' : 'Photos (plusieurs possibles)',
                style: ThixPolicy.labelStyle.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _pickImages,
                    icon: const Icon(Icons.photo_library_rounded, size: 18),
                    label: Text(_gallery.isEmpty ? 'Ajouter' : 'Ajouter (${_gallery.length})'),
                  ),
                ],
              ),
              if (_gallery.isNotEmpty) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 64,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _gallery.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) => Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(_gallery[i].bytes, width: 72, height: 56, fit: BoxFit.cover),
                        ),
                        Positioned(
                          right: 0,
                          top: 0,
                          child: GestureDetector(
                            onTap: () => setState(() => _gallery.removeAt(i)),
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                              child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (_withVideo.contains(_kind)) ...[
                const SizedBox(height: 14),
                Text('Vidéo (fichier ou lien YouTube / MP4)',
                    style: ThixPolicy.labelStyle.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: _saving ? null : _pickVideo,
                      icon: const Icon(Icons.video_call_rounded, size: 18),
                      label: Text(_videoBytes == null ? 'Choisir une vidéo' : 'Vidéo sélectionnée'),
                    ),
                    if (_videoBytes != null) ...[
                      const SizedBox(width: 8),
                      const Icon(Icons.check_circle_rounded, color: Af.green, size: 18),
                      IconButton(
                        onPressed: () => setState(() {
                          _videoBytes = null;
                          _videoName = null;
                        }),
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                TextField(controller: _videoUrl, decoration: _dec('Ou lien vidéo (YouTube, MP4, WebM…)')),
              ],
              if (_error != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: ThixPolicy.danger.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(ThixPolicy.rSm),
                  ),
                  child: SelectableText(
                    _error!,
                    style: ThixPolicy.captionStyle.copyWith(color: ThixPolicy.danger),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Af.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ThixPolicy.rFull)),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Publier', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Déjà publiés (${existing.length})',
                style: ThixPolicy.labelStyle.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              if (existing.isEmpty)
                Text('Rien de publié pour cette catégorie.', style: ThixPolicy.microStyle)
              else
                for (final it in existing)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Text(countryByCode(it.countryCode)?.flag ?? '🌍',
                        style: const TextStyle(fontSize: 22)),
                    title: Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(
                      '${countryByCode(it.countryCode)?.name ?? 'Toute l’Afrique'}'
                      '${it.hasVideo ? ' • Vidéo' : ''}'
                      '${it.allPhotos.length > 1 ? ' • ${it.allPhotos.length} photos' : ''}',
                      style: ThixPolicy.microStyle,
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: ThixPolicy.danger, size: 20),
                      onPressed: () => _delete(it),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
