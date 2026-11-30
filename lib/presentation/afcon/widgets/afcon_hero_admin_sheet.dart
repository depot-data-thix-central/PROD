// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/widgets/afcon_hero_admin_sheet.dart
// 🛠️ Édition du hero banner CAN 2027 — ADMIN uniquement
// Photos en qualité d'ORIGINE (sélecteur de fichiers, aucune compression),
// vitesse de défilement, mode « photo entière ». Aperçu en direct.
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/afcon_hero_settings.dart';

const _kGreen = Color(0xFF006B3F);
const _kGreenDeep = Color(0xFF0B4D33);
const _kText = Color(0xFF0B3B2B);
const _kMuted = Color(0xFF4A6A5C);
const _kFaint = Color(0xFF8AA196);
const _kLine = Color(0x1F006B3F);
const _kRed = Color(0xFFE5322D);
const _kOrange = Color(0xFFFF8F1F);

const int _kMaxUploadBytes = 20 * 1024 * 1024;

/// Sous cette largeur (px), une photo risque d'être floue sur le banner.
const int _kMinRecommendedWidth = 1400;

class AfconHeroAdminSheet extends StatefulWidget {
  final AfconHeroController controller;
  const AfconHeroAdminSheet({super.key, required this.controller});

  static Future<void> show(
    BuildContext context,
    AfconHeroController controller,
  ) async {
    HapticFeedback.mediumImpact();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AfconHeroAdminSheet(controller: controller),
    );
    // Fermé sans enregistrer → retour aux réglages publiés.
    controller.clearPreview();
  }

  @override
  State<AfconHeroAdminSheet> createState() => _AfconHeroAdminSheetState();
}

class _AfconHeroAdminSheetState extends State<AfconHeroAdminSheet> {
  late AfconHeroSettings _draft = widget.controller.saved;
  bool _uploading = false;
  bool _saving = false;
  String? _error;
  String? _warning;
  String? _info;

  void _apply(AfconHeroSettings s) {
    if (!mounted) return;
    setState(() => _draft = s);
    widget.controller.setPreview(s);
  }

  Future<Size?> _readSize(Uint8List bytes) async {
    try {
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      final desc = await ui.ImageDescriptor.encoded(buffer);
      final size = Size(desc.width.toDouble(), desc.height.toDouble());
      desc.dispose();
      buffer.dispose();
      return size;
    } catch (_) {
      return null;
    }
  }

  String _mb(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);

  Future<void> _pickImages() async {
    if (_uploading) return;
    final room = kAfconHeroMaxImages - _draft.images.length;
    if (room <= 0) {
      setState(() => _error = 'Maximum $kAfconHeroMaxImages photos.');
      return;
    }
    try {
      // FileType.custom = sélecteur de FICHIERS → original, sans compression.
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
        allowMultiple: true,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      setState(() {
        _uploading = true;
        _error = null;
        _warning = null;
        _info = null;
      });

      final urls = <String>[];
      final errors = <String>[];
      final warnings = <String>[];
      final infos = <String>[];

      for (final f in result.files.take(room)) {
        final ext = (f.extension ?? '').toLowerCase();
        if (!['jpg', 'jpeg', 'png', 'webp'].contains(ext)) {
          errors.add('${f.name} : format refusé');
          continue;
        }
        final bytes = f.bytes ??
            (f.path != null ? await File(f.path!).readAsBytes() : null);
        if (bytes == null) {
          errors.add('${f.name} : lecture impossible');
          continue;
        }
        if (bytes.length > _kMaxUploadBytes) {
          errors.add('${f.name} : plus de 20 Mo');
          continue;
        }

        final size = await _readSize(bytes);
        if (size != null && size.width < _kMinRecommendedWidth) {
          warnings.add(
            '${f.name} : ${size.width.toInt()}×${size.height.toInt()} px '
            '— risque de flou (idéal 1920×1080, paysage).',
          );
        }

        try {
          urls.add(await widget.controller.uploadImage(bytes, ext));
          final dims = size == null
              ? ''
              : '${size.width.toInt()}×${size.height.toInt()} px · ';
          infos.add('${f.name} : $dims${_mb(bytes.length)} Mo envoyés tels quels');
        } catch (e) {
          debugPrint('[AfconHeroAdmin] upload error: $e');
          errors.add('${f.name} : échec de l\'envoi');
        }
      }

      if (urls.isNotEmpty) {
        _apply(_draft.copyWith(images: [..._draft.images, ...urls]));
      }
      if (mounted) {
        setState(() {
          _error = errors.isEmpty ? null : errors.join('\n');
          _warning = warnings.isEmpty ? null : warnings.join('\n');
          _info = infos.isEmpty ? null : infos.join('\n');
        });
      }
    } catch (e) {
      debugPrint('[AfconHeroAdmin] pick error: $e');
      if (mounted) setState(() => _error = 'Impossible de lire les photos.');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _removeImage(String url) {
    HapticFeedback.selectionClick();
    _apply(_draft.copyWith(
      images: _draft.images.where((u) => u != url).toList(),
    ));
  }

  Future<void> _save() async {
    if (_saving) return;
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.controller.save(_draft);
      HapticFeedback.mediumImpact();
      nav.pop();
      messenger.showSnackBar(
        SnackBar(
          content: const Text('Hero banner mis à jour'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _kGreenDeep,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      );
    } catch (e) {
      debugPrint('[AfconHeroAdmin] save error: $e');
      if (mounted) {
        setState(() {
          _saving = false;
          _error =
              'Enregistrement refusé. Vérifie le rôle admin et le SQL afcon_hero_settings.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Container(
      constraints: BoxConstraints(maxHeight: h * 0.88),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: _kLine,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 6),
            child: Row(
              children: [
                const Icon(Icons.photo_library_rounded, color: _kGreen, size: 22),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Photos du hero banner',
                    style: TextStyle(
                      color: _kText,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, color: _kMuted),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Photos (${_draft.images.length}/$kAfconHeroMaxImages)',
                    style: const TextStyle(
                      color: _kText,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Envoyées telles quelles, sans compression (JPG / PNG / WebP, '
                    '20 Mo max). Idéal : paysage 1920 × 1080 px. Sans photo, le '
                    'banner affiche les 3 pays hôtes aux couleurs officielles.',
                    style: TextStyle(color: _kMuted, fontSize: 11.5, height: 1.35),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 84,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _addTile(),
                        for (final url in _draft.images) _thumb(url),
                      ],
                    ),
                  ),
                  if (_info != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _info!,
                      style: const TextStyle(
                        color: Color(0xFF15803D),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                  ],
                  if (_warning != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _warning!,
                      style: const TextStyle(
                        color: _kOrange,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Photo entière (sans recadrage)',
                              style: TextStyle(
                                color: _kText,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Aucun zoom ni découpe : la photo reste intacte, '
                              'une version floutée remplit les bords.',
                              style: TextStyle(
                                color: _kMuted,
                                fontSize: 11.5,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: _draft.fitContain,
                        activeColor: _kGreen,
                        onChanged: (v) => _apply(_draft.copyWith(fitContain: v)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const SizedBox(
                        width: 86,
                        child: Text(
                          'Vitesse',
                          style: TextStyle(
                            color: _kMuted,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Slider(
                          value: _draft.intervalSeconds.toDouble(),
                          min: 3,
                          max: 15,
                          divisions: 12,
                          activeColor: _kGreen,
                          onChanged: (v) =>
                              _apply(_draft.copyWith(intervalSeconds: v.round())),
                        ),
                      ),
                      SizedBox(
                        width: 40,
                        child: Text(
                          '${_draft.intervalSeconds} s',
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            color: _kText,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      style: const TextStyle(
                        color: _kRed,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 14 + bottom),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: (_saving || _uploading) ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kGreen,
                  disabledBackgroundColor: _kGreen.withOpacity(0.4),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Enregistrer pour tout le monde',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _addTile() {
    return GestureDetector(
      onTap: _pickImages,
      child: Container(
        width: 112,
        height: 84,
        margin: const EdgeInsets.only(right: 10),
        decoration: BoxDecoration(
          color: _kGreen.withOpacity(0.07),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _kGreen.withOpacity(0.35), width: 1.4),
        ),
        alignment: Alignment.center,
        child: _uploading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.2, color: _kGreen),
              )
            : const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_photo_alternate_rounded, color: _kGreen, size: 26),
                  SizedBox(height: 4),
                  Text(
                    'Ajouter',
                    style: TextStyle(
                      color: _kGreen,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _thumb(String url) {
    return Container(
      width: 112,
      height: 84,
      margin: const EdgeInsets.only(right: 10),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              memCacheWidth: 360, // miniature seulement
              placeholder: (_, __) => Container(color: _kLine),
              errorWidget: (_, __, ___) => Container(
                color: _kLine,
                child: const Icon(Icons.broken_image_rounded, color: _kFaint),
              ),
            ),
          ),
          Positioned(
            top: 5,
            right: 5,
            child: GestureDetector(
              onTap: () => _removeImage(url),
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: _kGreenDeep.withOpacity(0.85),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close_rounded, size: 15, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
