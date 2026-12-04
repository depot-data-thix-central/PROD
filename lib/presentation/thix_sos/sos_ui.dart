// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/sos/sos_ui.dart
// 🎨 THIX SOS — Design system institutionnel (charte CAF, clair, angles droits)
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:thix_id/l10n/app_localizations.dart';

// ─── Palette ───
class SC {
  SC._();
  static const green = Color(0xFF006B3F);
  static const greenDeep = Color(0xFF0B4D33);
  static const greenSoft = Color(0xFFE8F3EE);
  static const yellow = Color(0xFFFFD500);
  static const red = Color(0xFFC8102E);
  static const redSoft = Color(0xFFFDECEF);
  static const amber = Color(0xFFD97706);
  static const amberDark = Color(0xFF92400E);
  static const amberSoft = Color(0xFFFFF4E0);
  static const bg = Color(0xFFF4F7F5);
  static const surface = Colors.white;
  static const line = Color(0xFFD5DFDA);
  static const text = Color(0xFF0B3B2B);
  static const muted = Color(0xFF4A6A5C);
  static const faint = Color(0xFF8AA196);
  static const disabled = Color(0xFFE6ECE9);
}

const double kSR = 6; // rayon cartes
const double kSRs = 4; // rayon contrôles

TextStyle sosT(double s, {FontWeight w = FontWeight.w600, Color c = SC.text, double? h, double? ls}) =>
    GoogleFonts.inter(fontSize: s, fontWeight: w, color: c, height: h, letterSpacing: ls);

// ═══════════════════════════════════════════════════════════════════════════
// 🧰 UTILITAIRES (validation, erreurs, retry)
// ═══════════════════════════════════════════════════════════════════════════
class SosU {
  SosU._();

  static bool isValidId(String? id) => id != null && id.trim().length >= 8;

  static bool isValidUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    final uri = Uri.tryParse(url);
    return uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
  }

  static String safeInitial(String? name, {String fallback = '?'}) {
    if (name == null || name.trim().isEmpty) return fallback;
    return name.trim()[0].toUpperCase();
  }

  static String sanitize(String? input, {int maxLength = 200}) {
    if (input == null) return '';
    final s = input.replaceAll(RegExp(r'<[^>]*>'), '').replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '').trim();
    return s.length > maxLength ? s.substring(0, maxLength) : s;
  }

  static String friendlyError(dynamic e, AppLocalizations l10n) {
    final msg = e.toString().toLowerCase();
    if (msg.contains('timeout')) return l10n.t('sos_error_timeout');
    if (msg.contains('permission')) return l10n.t('sos_error_permission');
    if (msg.contains('network') || msg.contains('socket')) return l10n.t('sos_error_network');
    if (msg.contains('agora')) return l10n.t('sos_error_live');
    return l10n.t('sos_error_generic');
  }
}

Future<T> sosRetry<T>(
  Future<T> Function() fn, {
  required String label,
  Duration timeout = const Duration(seconds: 15),
  int maxRetries = 1,
}) async {
  int attempt = 0;
  while (true) {
    try {
      return await fn().timeout(timeout);
    } on TimeoutException {
      attempt++;
      if (attempt > maxRetries) {
        debugPrint('[SOS] ❌ $label: timeout after $attempt');
        rethrow;
      }
      debugPrint('[SOS] ⏱️ $label timeout — retry $attempt/$maxRetries');
      await Future.delayed(const Duration(milliseconds: 600));
    } catch (e) {
      attempt++;
      if (attempt > maxRetries) {
        debugPrint('[SOS] ❌ $label: $e');
        rethrow;
      }
      await Future.delayed(const Duration(milliseconds: 600));
    }
  }
}

void sosSnack(BuildContext context, String msg, {Color color = SC.green, Duration duration = const Duration(seconds: 3)}) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(msg, style: sosT(12.5, c: Colors.white)),
    backgroundColor: color,
    behavior: SnackBarBehavior.floating,
    duration: duration,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kSRs)),
  ));
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧱 STRUCTURE
// ═══════════════════════════════════════════════════════════════════════════
class SosScaffold extends StatelessWidget {
  final Widget body;
  const SosScaffold({super.key, required this.body});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.white),
      child: Scaffold(backgroundColor: SC.bg, body: body),
    );
  }
}

/// Bandeau tricolore CAF
class SosStripe extends StatelessWidget {
  const SosStripe({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox(
        height: 4,
        child: Row(children: [
          Expanded(flex: 6, child: ColoredBox(color: SC.green)),
          Expanded(flex: 1, child: ColoredBox(color: SC.yellow)),
          Expanded(flex: 2, child: ColoredBox(color: SC.red)),
        ]),
      );
}

/// Barre supérieure claire (gère elle-même la zone de statut)
class SosTopBar extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData leadingIcon;
  final VoidCallback? onLeading;
  final List<Widget> actions;
  const SosTopBar({
    super.key,
    required this.title,
    this.subtitle,
    this.leadingIcon = Icons.arrow_back_rounded,
    this.onLeading,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SosStripe(),
        Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: SC.line))),
          child: Row(children: [
            IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: Icon(leadingIcon, color: SC.text, size: 22),
              onPressed: onLeading ?? () => Navigator.maybePop(context),
            ),
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: sosT(16, w: FontWeight.w800)),
                if (subtitle != null) Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: sosT(11, w: FontWeight.w600, c: SC.muted)),
              ]),
            ),
            ...actions,
            const SizedBox(width: 4),
          ]),
        ),
      ]),
    );
  }
}

class SosCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? accent;
  final Color fill;
  final Color border;
  final VoidCallback? onTap;
  const SosCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.accent,
    this.fill = SC.surface,
    this.border = SC.line,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final inner = accent == null
        ? Padding(padding: padding, child: child)
        : IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(width: 4, color: accent),
              Expanded(child: Padding(padding: padding, child: child)),
            ]),
          );
    return Material(
      color: fill,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kSR), side: BorderSide(color: border)),
      child: onTap == null ? inner : InkWell(onTap: onTap, child: inner),
    );
  }
}

class SosSection extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SosSection(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Row(children: [
        Container(width: 3, height: 14, color: SC.green),
        const SizedBox(width: 8),
        Expanded(child: Text(text.toUpperCase(), style: sosT(11, w: FontWeight.w800, c: SC.muted, ls: 0.8))),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

class SosPill extends StatelessWidget {
  final String label;
  final Color color;
  final bool filled;
  final IconData? icon;
  const SosPill(this.label, {super.key, this.color = SC.green, this.filled = false, this.icon});

  @override
  Widget build(BuildContext context) {
    final fg = filled ? Colors.white : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: filled ? color : color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(kSRs),
        border: Border.all(color: filled ? color : color.withValues(alpha: 0.35)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 12, color: fg), const SizedBox(width: 4)],
        Text(label, style: sosT(10, w: FontWeight.w800, c: fg, ls: 0.4)),
      ]),
    );
  }
}

class SosChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color color;
  final VoidCallback? onTap;
  final bool filled;
  const SosChip({super.key, required this.label, this.icon, this.color = SC.green, this.onTap, this.filled = false});

  @override
  Widget build(BuildContext context) {
    final fg = filled ? Colors.white : color;
    return Semantics(
      button: onTap != null,
      label: label,
      child: Material(
        color: filled ? color : color.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kSRs), side: BorderSide(color: filled ? color : color.withValues(alpha: 0.4))),
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap!();
                },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[Icon(icon, size: 15, color: fg), const SizedBox(width: 6)],
              Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: sosT(11.5, w: FontWeight.w700, c: fg))),
            ]),
          ),
        ),
      ),
    );
  }
}

class SosStatTile extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final bool active;
  const SosStatTile({super.key, required this.icon, required this.label, required this.value, required this.active});

  @override
  Widget build(BuildContext context) {
    final c = active ? SC.green : SC.faint;
    return SosCard(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      child: Column(children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(kSRs)),
          child: Icon(icon, size: 17, color: c),
        ),
        const SizedBox(height: 6),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: sosT(9.5, w: FontWeight.w600, c: SC.muted)),
        Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: sosT(10.5, w: FontWeight.w800, c: c)),
      ]),
    );
  }
}

enum SosBtnKind { primary, danger, outline, outlineDanger, amber }

class SosBtn extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final SosBtnKind kind;
  final bool busy, expand;
  final double height;
  const SosBtn({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.kind = SosBtnKind.primary,
    this.busy = false,
    this.expand = true,
    this.height = 48,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null || busy;
    var (bg, fg, bd) = switch (kind) {
      SosBtnKind.primary => (SC.green, Colors.white, SC.green),
      SosBtnKind.danger => (SC.red, Colors.white, SC.red),
      SosBtnKind.outline => (Colors.white, SC.green, SC.green),
      SosBtnKind.outlineDanger => (Colors.white, SC.red, SC.red),
      SosBtnKind.amber => (SC.amberSoft, SC.amberDark, SC.amber),
    };
    if (onPressed == null && !busy) {
      bg = SC.disabled;
      fg = SC.faint;
      bd = SC.disabled;
    }
    return Semantics(
      button: true,
      enabled: !disabled,
      label: label.isEmpty ? null : label,
      child: SizedBox(
        width: expand ? double.infinity : null,
        height: height,
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kSRs), side: BorderSide(color: bd)),
          child: InkWell(
            onTap: disabled
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    onPressed!();
                  },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                if (busy)
                  SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: fg))
                else if (icon != null)
                  Icon(icon, size: 19, color: fg),
                if (label.isNotEmpty && (busy || icon != null)) const SizedBox(width: 8),
                if (label.isNotEmpty) Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: sosT(13.5, w: FontWeight.w800, c: fg))),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class SosAvatar extends StatelessWidget {
  final String? url;
  final String? name;
  final double size;
  final Color color;
  const SosAvatar({super.key, this.url, this.name, this.size = 44, this.color = SC.green});

  @override
  Widget build(BuildContext context) {
    final initial = Center(child: Text(SosU.safeInitial(name), style: sosT(size * 0.42, w: FontWeight.w800, c: color)));
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(kSR), border: Border.all(color: color.withValues(alpha: 0.30))),
      child: SosU.isValidUrl(url) ? Image.network(url!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => initial) : initial,
    );
  }
}

InputDecoration sosInput(String hint, {String? error}) {
  OutlineInputBorder b(Color c, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(kSRs), borderSide: BorderSide(color: c, width: w));
  return InputDecoration(
    hintText: hint,
    hintStyle: sosT(13, w: FontWeight.w500, c: SC.faint),
    errorText: error,
    filled: true,
    fillColor: Colors.white,
    counterText: '',
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: b(SC.line),
    enabledBorder: b(SC.line),
    focusedBorder: b(SC.green, 1.6),
    errorBorder: b(SC.red, 1.4),
    focusedErrorBorder: b(SC.red, 1.6),
  );
}

class SosEmpty extends StatelessWidget {
  final String text;
  final IconData icon;
  const SosEmpty(this.text, {super.key, this.icon = Icons.inbox_outlined});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: SosCard(
        padding: const EdgeInsets.all(18),
        child: Column(children: [
          Icon(icon, color: SC.faint, size: 28),
          const SizedBox(height: 8),
          Text(text, textAlign: TextAlign.center, style: sosT(12.5, w: FontWeight.w500, c: SC.muted, h: 1.4)),
        ]),
      ),
    );
  }
}

class SosErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const SosErrorState({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: SC.redSoft, borderRadius: BorderRadius.circular(kSR), border: Border.all(color: SC.red.withValues(alpha: 0.3))),
            child: const Icon(Icons.error_outline_rounded, color: SC.red, size: 34),
          ),
          const SizedBox(height: 14),
          Text(message, textAlign: TextAlign.center, style: sosT(14, w: FontWeight.w700)),
          const SizedBox(height: 16),
          SosBtn(label: l10n.t('common_retry'), icon: Icons.refresh_rounded, kind: SosBtnKind.danger, expand: false, onPressed: onRetry),
        ]),
      ),
    );
  }
}

class SosSkeleton extends StatefulWidget {
  final bool compact;
  const SosSkeleton({super.key, this.compact = false});
  @override
  State<SosSkeleton> createState() => _SosSkeletonState();
}

class _SosSkeletonState extends State<SosSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _box(double h, [double w = double.infinity]) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) => Opacity(
          opacity: 0.45 + 0.4 * _c.value,
          child: Container(height: h, width: w, decoration: BoxDecoration(color: SC.line, borderRadius: BorderRadius.circular(kSRs))),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (widget.compact) {
      return Padding(padding: const EdgeInsets.all(16), child: Column(children: [_box(16), const SizedBox(height: 8), _box(16)]));
    }
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _box(64),
          const SizedBox(height: 16),
          _box(24, 140),
          const SizedBox(height: 12),
          _box(120),
          const SizedBox(height: 16),
          _box(24, 180),
          const SizedBox(height: 12),
          _box(56),
        ]),
      ),
    );
  }
}

/// Fond « carte » (quadrillage discret)
class SosGridPainter extends CustomPainter {
  const SosGridPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = SC.green.withValues(alpha: 0.08)
      ..strokeWidth = 1;
    for (double x = 0; x <= size.width; x += 24) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (double y = 0; y <= size.height; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
