// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/models/afcon_sanitizer.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🛡️ SANITIZER — PROTECTION XSS / INJECTION / DoS
// ─ sanitizeText : texte brut, zéro balise, entités décodées puis neutralisées
// ─ sanitizeHtml : whitelist stricte de balises + attributs, schémas d'URL sûrs
// ─ Suppression totale de script/style/iframe/svg/form et des commentaires
// ─ Bornes de longueur anti-DoS sur les payloads volumineux
// ⚠️ Dépendance : html: ^0.15.4 (déjà déclarée au pubspec du module)
// ═══════════════════════════════════════════════════════════════════════════

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

class AfconSanitizer {
  AfconSanitizer._();

  /// Garde-fou DoS : aucun document démesuré n'est parsé.
  static const int _maxInputLength = 120000;

  static const Set<String> _allowedTags = {
    'p', 'br', 'b', 'strong', 'i', 'em', 'u', 's',
    'ul', 'ol', 'li', 'blockquote',
    'h1', 'h2', 'h3', 'h4',
    'a', 'span', 'small', 'sub', 'sup', 'code', 'pre', 'hr',
  };

  /// Balises supprimées avec tout leur contenu.
  static const Set<String> _stripWithContent = {
    'script', 'style', 'iframe', 'object', 'embed', 'noscript', 'template',
    'svg', 'math', 'form', 'input', 'button', 'select', 'textarea', 'option',
    'link', 'meta', 'base', 'frame', 'frameset', 'applet', 'audio', 'video',
    'source', 'track', 'canvas',
  };

  static const Set<String> _safeUrlSchemes = {'http', 'https', 'mailto', 'tel'};

  // ═════════════════════════════════════════════════════════════════════
  // 📝 TEXTE BRUT
  // ═════════════════════════════════════════════════════════════════════

  /// Neutralise toute balise / entité piégée. Conserve les retours à la ligne.
  static String sanitizeText(String input, {int maxLength = 1000}) {
    if (input.isEmpty) return '';
    final bounded = input.length > _maxInputLength
        ? input.substring(0, _maxInputLength)
        : input;

    final decoded = _decodeEntities(bounded);
    final extracted = html_parser.parseFragment(decoded).text ?? '';

    final cleaned = extracted
        .replaceAll(
          RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]'),
          '',
        )
        .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
        .trim();

    return cleaned.length > maxLength
        ? cleaned.substring(0, maxLength)
        : cleaned;
  }

  /// Variante mono-ligne (recherche, pseudos, titres courts).
  static String sanitizeLine(String input, {int maxLength = 120}) {
    final flat = sanitizeText(input, maxLength: maxLength)
        .replaceAll(RegExp(r'[\r\n]+'), ' ')
        .trim();
    return flat.length > maxLength ? flat.substring(0, maxLength) : flat;
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🧱 HTML RICHE (articles)
  // ═════════════════════════════════════════════════════════════════════

  static String sanitizeHtml(String input) {
    if (input.trim().isEmpty) return '';
    final bounded = input.length > _maxInputLength
        ? input.substring(0, _maxInputLength)
        : input;

    final fragment = html_parser.parseFragment(bounded);
    _scrubNode(fragment);
    return fragment.outerHtml;
  }

  static void _scrubNode(dom.Node node) {
    for (final child in List<dom.Node>.from(node.nodes)) {
      if (child is dom.Comment) {
        child.remove();
        continue;
      }
      if (child is! dom.Element) continue;

      final tag = (child.localName ?? '').toLowerCase();

      if (_stripWithContent.contains(tag)) {
        child.remove();
        continue;
      }

      if (!_allowedTags.contains(tag)) {
        // Balise inconnue : on conserve uniquement le texte, jamais le markup.
        child.replaceWith(dom.Text(child.text));
        continue;
      }

      _scrubAttributes(child, tag);
      _scrubNode(child);
    }
  }

  static void _scrubAttributes(dom.Element element, String tag) {
    for (final key in element.attributes.keys.toList()) {
      final name = key.toString().toLowerCase();
      final allowed = tag == 'a' && (name == 'href' || name == 'title');
      if (!allowed) {
        element.attributes.remove(key);
        continue;
      }
      if (name == 'href' && !_isSafeUrl(element.attributes[key] ?? '')) {
        element.attributes.remove(key);
      }
    }

    if (tag == 'a' && element.attributes.containsKey('href')) {
      element.attributes['rel'] = 'nofollow noopener noreferrer';
      element.attributes['target'] = '_blank';
    }
  }

  static bool _isSafeUrl(String raw) {
    final value = raw
        .replaceAll(RegExp(r'[\u0000-\u0020\u007F]'), '')
        .toLowerCase();
    if (value.isEmpty) return false;
    if (value.startsWith('//')) return false;

    final scheme = RegExp(r'^([a-z0-9+.\-]+):').firstMatch(value)?.group(1);
    if (scheme == null) {
      return value.startsWith('/') || value.startsWith('#');
    }
    return _safeUrlSchemes.contains(scheme);
  }

  // ═════════════════════════════════════════════════════════════════════
  // ✅ VALIDATIONS MÉTIER
  // ═════════════════════════════════════════════════════════════════════

  /// Pseudo : 3 à 30 caractères, lettres / chiffres / underscore.
  static bool isValidUsername(String input) =>
      RegExp(r'^[a-zA-Z0-9_]{3,30}$').hasMatch(sanitizeLine(input));

  static String sanitizeBio(String input) => sanitizeText(input, maxLength: 500);

  /// URL d'image / média : https uniquement, longueur bornée.
  static String? sanitizeMediaUrl(String? input) {
    if (input == null) return null;
    final value = input.trim();
    if (value.isEmpty || value.length > 2048) return null;
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) return null;
    if (uri.scheme != 'https' && uri.scheme != 'http') return null;
    return uri.toString();
  }

  /// Score de match / prédiction : borne dure contre les valeurs absurdes.
  static bool isValidScore(int value, {int max = 30}) =>
      value >= 0 && value <= max;

  // ═════════════════════════════════════════════════════════════════════
  // 🔣 ENTITÉS HTML
  // ═════════════════════════════════════════════════════════════════════

  static String _decodeEntities(String input) {
    var out = input
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .replaceAll('&nbsp;', ' ');

    out = out.replaceAllMapped(
      RegExp(r'&#(x?)([0-9a-fA-F]{1,6});'),
      (m) {
        final hex = m.group(1) == 'x';
        final code = int.tryParse(m.group(2)!, radix: hex ? 16 : 10);
        if (code == null || code < 0 || code > 0x10FFFF) return '';
        return String.fromCharCode(code);
      },
    );

    // &amp; en dernier : évite le double-décodage.
    return out.replaceAll('&amp;', '&');
  }
}
