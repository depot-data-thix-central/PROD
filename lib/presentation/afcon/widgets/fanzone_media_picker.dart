// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/widgets/fanzone_media_picker.dart
// 📸 SÉLECTEUR MÉDIA FAN ZONE — OUVERT À TOUS (users connectés)
// ─ Choisit une photo ou une vidéo (file_picker : mobile + web)
// ─ Upload dans le bucket Supabase Storage "fan-media" via le notifier
// ─ Retourne l'URL publique + le type (image/vidéo) au composer
// ─ Zéro mock · aucune donnée factice · charte claire (pas de noir)
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/fanzone_models.dart';
import '../providers/fanzone_provider.dart';

const _kGreen = Color(0xFF006B3F);
const _kGreenDeep = Color(0xFF0B4D33);
const _kCyan = Color(0xFF19B9E8);
const _kRed = Color(0xFFE5322D);
const _kText = Color(0xFF0B3B2B);
const _kMuted = Color(0xFF4A6A5C);
const _kFaint = Color(0xFF8AA196);
const _kLine = Color(0x1F006B3F);

/// Résultat d'une sélection réussie.
class FanMediaPick {
  const FanMediaPick({
    required this.url,
    required this.type,
    this.fileName,
  });
  final String url;
  final FanMediaType type;
  final String? fileName;
}

class FanZoneMediaPicker extends ConsumerStatefulWidget {
  const FanZoneMediaPicker({super.key, required this.onPicked});

  /// Appelé une seule fois, après upload réussi, puis la sheet se ferme.
  final void Function(FanMediaPick pick) onPicked;

  /// Ouvre la sheet de sélection. Retourne true si un média a été choisi.
  static Future<bool> show(
    BuildContext context, {
    required void Function(FanMediaPick pick) onPicked,
  }) async {
    final res = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FanZoneMediaPicker(onPicked: onPicked),
    );
    return res ?? false;
  }

  @override
  ConsumerState<FanZoneMediaPicker> createState() => _FanZoneMediaPickerState();
}

class _FanZoneMediaPickerState extends ConsumerState<FanZoneMediaPicker> {
  bool _busy = false;
  String? _error;

  // Mappage extension → MIME (le bucket/lecteur en a besoin).
  static String _mimeFor(String ext, FanMediaType type) {
    final e = ext.toLowerCase();
    if (type == FanMediaType.video) {
      switch (e) {
        case 'mov':
          return 'video/quicktime';
        case 'webm':
          return 'video/webm';
        case 'mkv':
          return 'video/x-matroska';
        default:
          return 'video/mp4';
      }
    }
    switch (e) {
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      case 'heic':
      case 'heif':
        return 'image/heic';
      default:
        return 'image/jpeg';
    }
  }

  Future<void> _pick({required bool asVideo}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await FilePicker.platform.pickFiles(
        type: asVideo ? FileType.video : FileType.image,
        allowMultiple: false,
        withData: true, // bytes en mémoire (indispensable sur web)
      );
      if (result == null || result.files.isEmpty) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      final f = result.files.first;
      final bytes = await _bytesOf(f);
      if (bytes == null || bytes.isEmpty) {
        if (mounted) {
          setState(() {
            _busy = false;
            _error = 'Fichier illisible ou vide.';
          });
        }
        return;
      }
      final ext = (f.extension ?? (asVideo ? 'mp4' : 'jpg')).toLowerCase();
      final type = asVideo ? FanMediaType.video : FanMediaType.image;
      final url = await ref.read(fanZoneProvider.notifier).uploadMedia(
            bytes: bytes,
            fileName: f.name.isNotEmpty ? f.name : 'media.$ext',
            contentType: _mimeFor(ext, type),
          );
      if (!mounted) return;
      if (url == null || url.isEmpty) {
        setState(() {
          _busy = false;
          _error = ref.read(fanZoneProvider).errorMessage ??
              'Envoi impossible. Vérifiez le bucket "fan-media".';
        });
        return;
      }
      HapticFeedback.mediumImpact();
      widget.onPicked(FanMediaPick(url: url, type: type, fileName: f.name));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Erreur : $e';
        });
      }
    }
  }

  /// Récupère les octets : `bytes` direct sur web, sinon lecture du chemin.
  Future<Uint8List?> _bytesOf(PlatformFile f) async {
    if (f.bytes != null && f.bytes!.isNotEmpty) return f.bytes;
    final path = f.path;
    if (path == null || path.isEmpty) return null;
    try {
      // lecture fichier (mobile/desktop)
      // ignore: avoid_print
      return await File(path).readAsBytes();
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = ref.watch(afconAuthProvider).isSignedIn;
    return Directionality(
      textDirection: Directionality.of(context),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(
              18, 12, 18, MediaQuery.of(context).viewInsets.bottom + 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _kGreen.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _kGreen.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _kGreen.withOpacity(0.3)),
                    ),
                    child: const Icon(Icons.add_a_photo_rounded,
                        color: _kGreen, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Ajouter une photo ou une vidéo',
                        style: const TextStyle(
                            color: _kText,
                            fontSize: 15,
                            fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Ouvert à tous les supporters connectés. Le média sera joint à votre post.',
                style: const TextStyle(color: _kMuted, fontSize: 11, height: 1.4),
              ),
              const SizedBox(height: 14),
              if (!signedIn)
                _Notice(
                  icon: Icons.lock_outline_rounded,
                  color: _kRed,
                  text: 'Connectez-vous d\'abord pour envoyer un média.',
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _PickButton(
                      icon: Icons.photo_library_rounded,
                      label: 'Choisir une photo',
                      color: _kGreen,
                      enabled: !_busy,
                      onTap: () => _pick(asVideo: false),
                    ),
                    const SizedBox(height: 10),
                    _PickButton(
                      icon: Icons.videocam_rounded,
                      label: 'Choisir une vidéo',
                      color: _kCyan,
                      enabled: !_busy,
                      onTap: () => _pick(asVideo: true),
                    ),
                  ],
                ),
              if (_busy) ...[
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: _kGreen)),
                    const SizedBox(width: 10),
                    const Text('Envoi en cours…',
                        style: TextStyle(
                            color: _kMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                _Notice(icon: Icons.error_outline_rounded, color: _kRed, text: _error!),
              ],
              const SizedBox(height: 8),
              TextButton(
                onPressed: _busy ? null : () => Navigator.of(context).pop(false),
                child: const Text('Annuler',
                    style: TextStyle(color: _kFaint, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickButton extends StatelessWidget {
  const _PickButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.enabled,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withOpacity(enabled ? 0.10 : 0.04),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withOpacity(enabled ? 0.35 : 0.15)),
          ),
          child: Row(
            children: [
              Icon(icon, color: color.withOpacity(enabled ? 1 : 0.4), size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(label,
                    style: TextStyle(
                        color: color.withOpacity(enabled ? 1 : 0.5),
                        fontSize: 13,
                        fontWeight: FontWeight.w800)),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: color.withOpacity(enabled ? 0.6 : 0.25), size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.color, required this.text});
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: TextStyle(
                    color: _kMuted, fontSize: 11, height: 1.4)),
          ),
        ],
      ),
    );
  }
}
