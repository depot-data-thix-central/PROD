// lib/presentation/mon_pays/africa/africa_design.dart
//
// AFRIQUE DÉCOUVERTE v8 — DESIGN SYSTEM
// • Fond blanc, aucune couleur or : les anciens jetons "gold" sont désormais bleus
// • Rouge réservé au Chef de l'État (cadre) et aux alertes
// • Classement hiérarchique des autorités (FR + EN)

import 'dart:ui' show ImageFilter;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

// ============================================================================
// TOKENS
// ============================================================================
class Ad {
  Ad._();

  static const Color ink = Color(0xFF0B1F3A);
  static const Color inkSoft = Color(0xFF1A355F);

  // Anciennement "or" → bleu (noms conservés pour ne rien casser)
  static const Color gold = Color(0xFF5B9BFF); // bleu clair (sur fonds sombres)
  static const Color goldDeep = Color(0xFF1D4ED8); // bleu soutenu (sur fond blanc)
  static const Color goldSoft = Color(0xFFDBE7FF); // bleu très pâle

  static const Color ivory = Colors.white; // fond blanc
  static const Color mist = Color(0xFFF3F5F9);
  static const Color line = Color(0xFFE4E7EC);
  static const Color green = Color(0xFF2F6B4F);
  static const Color text = Color(0xFF1B2433);
  static const Color muted = Color(0xFF6B7585);
  static const Color danger = Color(0xFFB42318);
  static const Color red = Color(0xFFCE1126); // cadre du Chef de l'État
  static const String serif = 'serif';

  static List<BoxShadow> shadow([double o = 0.06]) => [
        BoxShadow(color: ink.withOpacity(o), blurRadius: 20, offset: const Offset(0, 8)),
      ];
}

// ============================================================================
// TEXTE
// ============================================================================
String adNorm(String s) {
  const from = 'àâäáãåçéèêëíìîïñóòôöõúùûüýÿ';
  const to = 'aaaaaaceeeeiiiinooooouuuuyy';
  final b = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    final ch = String.fromCharCode(r);
    final i = from.indexOf(ch);
    if (i >= 0) {
      b.write(to[i]);
    } else if (ch == "'" || ch == '’' || ch == '-' || ch == '_') {
      b.write(' ');
    } else {
      b.write(ch);
    }
  }
  return b.toString();
}

/// « President De La Republique » → « Président de la République »
String adTitleCase(String? input) {
  final s = (input ?? '').trim();
  if (s.isEmpty) return s;
  const small = {'de', 'du', 'des', 'la', 'le', 'les', 'et', 'd', 'l', 'au', 'aux', 'en', 'a', 'of', 'the', 'and'};
  const fix = {
    'president': 'Président',
    'presidente': 'Présidente',
    'republique': 'République',
    'senat': 'Sénat',
    'assemblee': 'Assemblée',
    'premiere': 'Première',
    'etat': 'État',
    'federale': 'Fédérale',
    'federal': 'Fédéral',
    'democratique': 'Démocratique',
    'secretaire': 'Secrétaire',
    'general': 'Général',
    'generale': 'Générale',
  };
  return s.replaceAllMapped(RegExp(r'[A-Za-zÀ-ÿ]+'), (m) {
    final w = m[0]!;
    final key = adNorm(w);
    if (fix.containsKey(key)) return fix[key]!;
    if (small.contains(key) && m.start > 0) return w.toLowerCase();
    if (w.length > 1 && w.length <= 4 && w == w.toUpperCase()) return w;
    final lower = w.toLowerCase();
    return lower[0].toUpperCase() + lower.substring(1);
  });
}

String adInitials(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return '?';
  if (words.length == 1) {
    final w = words.first;
    return (w.length >= 2 ? w.substring(0, 2) : w).toUpperCase();
  }
  return (words[0][0] + words[1][0]).toUpperCase();
}

// ============================================================================
// CLASSEMENT HIÉRARCHIQUE DES AUTORITÉS (FR + EN)
// 1 Chef de l'État · 2 Vice-président · 3 Premier ministre · 4 Sénat ·
// 5 Assemblée · 6 Cours suprêmes · 7 Ministre d'État · 8 Vice-PM ·
// 9 Ministres · 99 autres.
// Pour changer l'ordre protocolaire, modifier uniquement ces nombres.
// ============================================================================
int authorityRank(String? raw) {
  final t = adNorm(raw ?? '');
  bool has(String s) => t.contains(s);

  final vice = has('vice') || has('deputy');
  final isPresident = has('president') || has('presiden') || has('speaker');
  final isPrime = has('prime minister') || (has('premier') && has('ministre')) || has('chef du gouvernement') || has('head of government');
  final isSenate = has('senat');
  final isAssembly = has('assemblee') || has('assembly') || has('chambre') || has('parlement') || has('parliament') || has('deputies');
  final isCourt = has('cour ') || has('court') || has('justice') || has('constitutionnel') || has('constitutional');

  if (vice) {
    if (isPrime) return 8;
    if (isSenate || isAssembly || isCourt) return 30;
    if (isPresident || has('republi')) return 2;
    return 30;
  }
  if (has('chef de l etat') || has('chef d etat') || has('head of state')) return 1;
  if (isPrime) return 3;
  if (isSenate && isPresident) return 4;
  if (isAssembly && isPresident) return 5;
  if (isCourt && (isPresident || has('chief'))) return 6;
  if (isPresident && has('republi')) return 1;
  if (has('ministre d etat') || has('minister of state')) return 7;
  if (has('ministre') || has('minister')) return 9;
  if (isPresident) return 1; // « Président » seul
  return 99;
}

/// Tri stable par rang hiérarchique (à rang égal : ordre d'origine).
List<T> sortByAuthority<T>(Iterable<T> items, String? Function(T) titleOf) {
  final list = items.toList();
  final order = List<int>.generate(list.length, (i) => i);
  order.sort((a, b) {
    final c = authorityRank(titleOf(list[a])).compareTo(authorityRank(titleOf(list[b])));
    return c != 0 ? c : a.compareTo(b);
  });
  return [for (final i in order) list[i]];
}

// ============================================================================
// ICÔNES
// ============================================================================
class AdIcons {
  AdIcons._();

  static IconData forLabel(String label) {
    final t = adNorm(label);
    bool has(String s) => t.contains(s);
    if (has('culture') || has('patrimoine') || has('tradition')) return Icons.museum_outlined;
    if (has('tourisme') || has('destination') || has('itineraire') || has('voyage')) {
      return Icons.travel_explore_outlined;
    }
    if (has('econom') || has('invest') || has('entreprise') || has('business')) return Icons.trending_up_rounded;
    if (has('institution') || has('gouvern') || has('autorite')) return Icons.account_balance_outlined;
    if (has('actualite') || has('news') || has('presse') || has('info')) return Icons.newspaper_outlined;
    if (has('histoire') || has('civilis') || has('figure')) return Icons.history_edu_outlined;
    if (has('visa') || has('passeport') || has('document')) return Icons.badge_outlined;
    if (has('sos') || has('urgence') || has('securite')) return Icons.health_and_safety_outlined;
    if (has('traduc') || has('langue')) return Icons.translate_rounded;
    if (has('quiz')) return Icons.quiz_outlined;
    if (has('checklist')) return Icons.checklist_rounded;
    if (has('video') || has('reportage')) return Icons.play_circle_outline_rounded;
    if (has('afcon') || has('can ') || has('sport') || has('event') || has('evenement') || has('agenda')) {
      return Icons.emoji_events_outlined;
    }
    if (has('cuisine') || has('gastronom') || has('restaurant')) return Icons.restaurant_outlined;
    if (has('hotel') || has('heberg')) return Icons.hotel_outlined;
    if (has('transport') || has('vol')) return Icons.flight_outlined;
    if (has('musique') || has('danse')) return Icons.music_note_outlined;
    if (has('nature') || has('parc') || has('faune')) return Icons.park_outlined;
    if (has('opportun') || has('bourse') || has('emploi')) return Icons.work_outline_rounded;
    if (has('carte') || has('map')) return Icons.map_outlined;
    if (has('sante')) return Icons.medical_services_outlined;
    if (has('education') || has('universit') || has('ecole')) return Icons.school_outlined;
    if (has('meteo')) return Icons.wb_sunny_outlined;
    if (has('monnaie') || has('change')) return Icons.payments_outlined;
    if (has('ambassade')) return Icons.apartment_outlined;
    if (has('loi') || has('droit')) return Icons.gavel_rounded;
    if (has('merveille') || has('wonder')) return Icons.landscape_outlined;
    if (has('peuple') || has('communaut')) return Icons.groups_outlined;
    return Icons.explore_outlined;
  }
}

// ============================================================================
// GLASSMORPHISM (usage modéré)
// ============================================================================
class AdGlass extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final double blur;
  final Color tint;
  final double tintOpacity;

  const AdGlass({
    super.key,
    required this.child,
    this.radius = 18,
    this.padding = const EdgeInsets.all(12),
    this.blur = 14,
    this.tint = Colors.white,
    this.tintOpacity = 0.16,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: tint.withOpacity(tintOpacity),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withOpacity(0.38), width: 1),
          ),
          child: child,
        ),
      ),
    );
  }
}

// ============================================================================
// IMAGES
// ============================================================================
class AdGradientBox extends StatelessWidget {
  final List<Color> colors;
  final IconData? icon;
  const AdGradientBox({super.key, this.colors = const [Ad.inkSoft, Ad.ink], this.icon});

  @override
  Widget build(BuildContext context) {
    final cs = colors.length >= 2 ? colors : [colors.first, colors.first];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: cs, begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: icon == null
          ? const SizedBox.expand()
          : Center(child: Icon(icon, color: Colors.white.withOpacity(0.28), size: 30)),
    );
  }
}

class AdPhoto extends StatelessWidget {
  final String? url;
  final BoxFit fit;
  final Alignment alignment;
  final Widget fallback;

  const AdPhoto({
    super.key,
    required this.url,
    required this.fallback,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
  });

  @override
  Widget build(BuildContext context) {
    final u = (url ?? '').trim();
    if (!(u.startsWith('http://') || u.startsWith('https://'))) return fallback;
    return CachedNetworkImage(
      imageUrl: u,
      fit: fit,
      alignment: alignment,
      width: double.infinity,
      height: double.infinity,
      fadeInDuration: const Duration(milliseconds: 350),
      placeholder: (_, __) => const ColoredBox(color: Ad.mist),
      errorWidget: (_, __, ___) => fallback,
    );
  }
}

// ============================================================================
// PORTRAIT (photo ronde + anneau, pastille facultative)
// ============================================================================
class AdPortrait extends StatelessWidget {
  final String? url;
  final String name;
  final double size;
  final Color ringColor;
  final double ringWidth;
  final String? badge;
  final BoxFit fit;

  const AdPortrait({
    super.key,
    required this.url,
    required this.name,
    this.size = 56,
    this.ringColor = Ad.goldSoft,
    this.ringWidth = 2,
    this.badge,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final initials = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Ad.inkSoft, Ad.ink],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        adInitials(name),
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * 0.32, letterSpacing: 0.5),
      ),
    );

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: ringColor, width: ringWidth),
              ),
              child: ClipOval(
                child: AdPhoto(url: url, fit: fit, alignment: Alignment.topCenter, fallback: initials),
              ),
            ),
          ),
          if (badge != null)
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Ad.goldDeep,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Text(
                  badge!,
                  style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w900, height: 1),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================================
// CARTE PHOTO ÉDITORIALE
// ============================================================================
class AdPhotoCard extends StatelessWidget {
  final String? imageUrl;
  final String title;
  final String? subtitle;
  final String? tag;
  final String? flag;
  final bool hasVideo;
  final double? width;
  final double? height;
  final VoidCallback? onTap;
  final List<Color>? fallback;
  final IconData? fallbackIcon;
  final double titleSize;
  final int titleLines;
  final double radius;
  final bool serif;

  const AdPhotoCard({
    super.key,
    required this.title,
    this.imageUrl,
    this.subtitle,
    this.tag,
    this.flag,
    this.hasVideo = false,
    this.width,
    this.height,
    this.onTap,
    this.fallback,
    this.fallbackIcon,
    this.titleSize = 14,
    this.titleLines = 2,
    this.radius = 20,
    this.serif = false,
  });

  @override
  Widget build(BuildContext context) {
    final card = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AdPhoto(
            url: imageUrl,
            fallback: AdGradientBox(colors: fallback ?? const [Ad.inkSoft, Ad.ink], icon: fallbackIcon),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Ad.ink.withOpacity(0.88)],
                stops: const [0.38, 1],
              ),
            ),
          ),
          if (flag != null)
            Positioned(
              left: 10,
              top: 10,
              child: AdGlass(
                radius: 12,
                blur: 10,
                tintOpacity: 0.22,
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                child: Text(flag!, style: const TextStyle(fontSize: 13)),
              ),
            ),
          if (hasVideo)
            Center(
              child: AdGlass(
                radius: 30,
                blur: 10,
                tintOpacity: 0.25,
                padding: const EdgeInsets.all(9),
                child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 24),
              ),
            ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if ((tag ?? '').isNotEmpty) ...[
                  Text(
                    tag!.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Ad.gold, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.1),
                  ),
                  const SizedBox(height: 4),
                ],
                Text(
                  title,
                  maxLines: titleLines,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: titleSize,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    fontFamily: serif ? Ad.serif : null,
                  ),
                ),
                if ((subtitle ?? '').isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white.withOpacity(0.82), fontSize: 10.5, height: 1.25),
                  ),
                ],
              ],
            ),
          ),
          Positioned.fill(
            child: Material(
              color: Colors.transparent,
              child: InkWell(onTap: onTap, splashColor: Colors.white24, highlightColor: Colors.white10),
            ),
          ),
        ],
      ),
    );

    if (width != null || height != null) {
      return SizedBox(width: width, height: height, child: card);
    }
    return card;
  }
}

// ============================================================================
// COMPOSANTS COMMUNS
// ============================================================================
class AdCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  const AdCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 22});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Ad.line),
        boxShadow: Ad.shadow(0.045),
      ),
      child: child,
    );
  }
}

class AdSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? actionText;
  final VoidCallback? onAction;
  final VoidCallback? onAdd;

  const AdSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionText,
    this.onAction,
    this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: Ad.serif,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: Ad.ink,
                  height: 1.15,
                ),
              ),
              if ((subtitle ?? '').isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: Ad.muted, height: 1.25)),
              ],
            ],
          ),
        ),
        if (onAdd != null)
          InkWell(
            onTap: onAdd,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 28,
              height: 28,
              margin: const EdgeInsets.only(left: 8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Ad.goldDeep, width: 1.2),
              ),
              child: const Icon(Icons.add_rounded, size: 16, color: Ad.goldDeep),
            ),
          ),
        if (actionText != null && onAction != null)
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 2, 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(actionText!,
                      style: const TextStyle(
                          color: Ad.goldDeep, fontSize: 12.5, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 2),
                  const Icon(Icons.arrow_forward_rounded, size: 14, color: Ad.goldDeep),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class AdEmpty extends StatelessWidget {
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  const AdEmpty({
    super.key,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
      decoration: BoxDecoration(color: Ad.mist, borderRadius: BorderRadius.circular(16)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Ad.muted, size: 28),
          const SizedBox(height: 8),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Ad.muted, fontSize: 12.5, height: 1.35)),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.add_rounded, size: 16),
              label: Text(actionLabel!),
              style: OutlinedButton.styleFrom(
                foregroundColor: Ad.goldDeep,
                side: const BorderSide(color: Ad.goldDeep),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class AdSkeleton extends StatelessWidget {
  final double height;
  const AdSkeleton(this.height, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(color: Ad.mist, borderRadius: BorderRadius.circular(16)),
      child: const Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2, color: Ad.goldDeep),
        ),
      ),
    );
  }
}
