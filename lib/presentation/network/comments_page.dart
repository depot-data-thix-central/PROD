// lib/presentation/network/widgets/comments_page.dart
// ============================================================================
// COMMENTAIRES — v2 « charte THIX HUB »
// • 🎨 Palette neutre _Ui (identique network_pro_home), verre dépoli, pilules
//   noires, toasts pill, dialogs neutres radius 20, connecteurs gris.
// • 🆕 Tri Récents/Populaires, compteur, double-tap like, réactions locales
//   persistées, viewer image zoom, textes longs repliables, countdown auto,
//   partage https, compteur de caractères.
// • Logique métier inchangée : brouillons, rate-limit, audio, images, pin,
//   report, edit, delete, threads imbriqués.
// ============================================================================
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:thix_id/models/network_post.dart';
import 'package:thix_id/models/comment.dart';
import 'package:thix_id/features/network/data/network_service_provider.dart';
import 'package:thix_id/features/network/presentation/providers/comments_provider.dart';
import 'package:thix_id/presentation/network/widgets/post_card.dart';
import 'package:thix_id/features/auth/presentation/providers/auth_controller.dart';
import 'package:thix_id/models/certification_tier.dart';
import 'package:thix_id/presentation/certification/widgets/certification_name_badge.dart';
import 'package:thix_id/features/network/presentation/providers/user_profile_providers.dart';
import 'package:thix_id/presentation/certification/certification_tiers_page.dart';
import 'package:timeago/timeago.dart' as timeago;

// ============================================================================
// 🎨 PALETTE NEUTRE — copie exacte de network_pro_home (_Ui) + accents HUB
// ============================================================================
class _Ui {
  static const Color live = Color(0xFFE5484D);
  static bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color bg(BuildContext c) => dark(c) ? const Color(0xFF000000) : Colors.white;
  static Color soft(BuildContext c) => dark(c) ? const Color(0xFF1C1C1E) : const Color(0xFFF4F4F5);
  static Color text(BuildContext c) => dark(c) ? Colors.white : const Color(0xFF111111);
  static Color grey(BuildContext c) => dark(c) ? const Color(0xFFA1A1AA) : const Color(0xFF6B6B70);
  static Color line(BuildContext c) => dark(c) ? const Color(0xFF2C2C2E) : const Color(0xFFE8E8EA);
}

const Color _kGreen = Color(0xFF22C55E);
const Color _kGold = Color(0xFFF59E0B);
const Color _kBlue = Color(0xFF3B82F6);

// ============================================================================
// VALIDATEURS (inchangés)
// ============================================================================
class _CommentValidators {
  _CommentValidators._();

  static const int maxCommentLength = 2000;
  static const int maxAudioDurationSeconds = 30;
  static const int maxImageSizeMB = 10;
  static const int rateLimitSeconds = 30;
  static const int collapseThreshold = 320; // 🆕 textes longs repliés

  static String sanitize(String? input, {int maxLength = maxCommentLength}) {
    if (input == null || input.trim().isEmpty) return '';
    final doc = html_parser.parse(input);
    var sanitized = doc.body?.text ?? input;
    sanitized = sanitized
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll(RegExp(r'javascript:', caseSensitive: false), '')
        .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '')
        .trim();
    return sanitized.length > maxLength ? sanitized.substring(0, maxLength) : sanitized;
  }

  static List<String> extractMentions(String text) {
    final regex = RegExp(r'@(\w+)');
    return regex.allMatches(text).map((m) => m.group(1)!).toList();
  }

  static bool hasMention(String text) => RegExp(r'@\w+').hasMatch(text);
}

// ============================================================================
// EMOJIS / REACTIONS / OBJETS / DRAPEAUX (listes inchangées)
// ============================================================================
const List<String> _emojis = [
  '😀','😃','😄','😁','😆','😅','😂','🤣','😊','😇',
  '🙂','🙃','😉','😌','😍','🥰','😘','😗','😙','😚',
  '😋','😛','😜','😝','🤑','🤗','🤭','🤫','🤔','🤐',
  '😐','😑','😶','😏','😒','🙄','😬','😮‍','😔','😪',
  '🤤','😴','😷','🤒','🤕','🤢','🤮','🥵','🥶','🥴',
  '😵','😵‍💫','🤯','🤠','🥳','🥸','😎','🤓','🧐','😕',
  '😟','🙁','☹️','😮','😯','😲','😳','🥺','😦','😧',
  '😨','😰','😥','😢','😭','😱','😖','😣','😞','😓',
  '😩','😫','🥱','😤','😡','😠','🤬','','👹','',
  '','💀','️','👽','','🤖','💩','😺','😸','😹',
  '😻','😼','😽','🙀','😿','😾','🫠','🫡','','🫣',
  '🫤','','🫨','','🥹','','🫶','','😈','👿',
  '😺','😸','😹','😻','😼','😽','🙀','😿','😾','🙈',
  '🙉','','💯','✨','🔥','⭐','🌟','💫','💥','💢',
];

const List<String> _reactions = [
  '👍','','👌','','🤏','️','🤞','🫰','🤟','🤘',
  '🤙','','👉','','👇','️','🖕','👋','🤚','️',
  '✋','🖖','👏','','👐','🤲','🤝','','💪','',
  '✍️','💅','🤳','','✊','🤛','🤜','🫶','🫂','',
  '🫴','🫵','🫱','🫲','🫸','🫷',
  '❤️','🧡','💛','💚','💙','💜','🖤','','🤎','',
  '🩵','🩶','💔','❤️‍🔥','❤️‍🩹','❣️','💕','💞','💓','💗',
  '💖','💘','💝','💟','♥️','💌','💋',
  '😀','😃','😄','😁','😆','😅','😂','','😊','😇',
  '🙂','😉','🥰','😍','😘','🤩','🥳','😎','🤗','😺',
  '😸','😹','😻','😼','😽',
  '🤣','😂','😆','😅','😹','🤭','','😜','😝','😛',
  '😏','🙈','🙉','🙊',
  '😮','😯','😲','😳','🤯','😱','🫨','😵','😵‍💫','🤨',
  '🧐','😦','😧','😨','😰',
  '😔','😟','🙁','☹️','😞','😓','😩','😫','🥺','😢',
  '😭','😥','😪','😿','🥹',
  '😐','😑','😶','😒','🙄','😤','😡','😠','🤬','👿',
  '😈','💢','💥',
  '✅','☑️','✔️','👍','👌','','🙌','','⭐','🌟',
  '🏆','🥇','','💡','',
  '❌','🚫','⛔','️','👎','🙅','🤦','😒','🙄','❗',
  '❓','‼️','⁉️',
  '💪','🔥','','🚀','','⭐','✨','','💯','',
  '','🥈','','🏅','️','👑','💎','🎯',
  '🎉','🎊','','🎈','','🎂','🍰','🍾','🥂','🏆',
  '🥇','🥈','','🎖️','👑','🎆','🎇','🪩','🪅',
  '🤔','🧐','','🤓','😐','😑','😶','','🫥','💭',
  '💡','❓','❔','⁉️','🧠',
  '🤝','','🙏','','❤️','💪','👏','🙌','','❤️‍',
  '💚','💙','🤍',
  '😍','🥰','','🤯','','🙌','❤️','🔥','💎','👑',
  '🌟','✨','💯',
  '😮‍💨','😪','😴','🥱','','🫠','😵‍💫',
  '💯','🔥','✨','⭐','🌟','💫','⚡','💥','💢','☀️',
  '🌈','🎯','','💎','',
];

const List<String> _objects = [
  '📱','💻','🖥️','⌨️','️','🖨️','💾','💿','📀','📷',
  '📸','📹','','🎥','️','📡','️','📟','🔌','🔋',
  '🔦','💡','','🔎','️','🎮','💽',
  '📝','','📃','','📊','','📉','','📌','',
  '','🖇️','📐','📏','✏️','✒️','🖊️','🖋️','️','📁',
  '📂','️','🗃️','🗑️','','📬','','📮','','📚',
  '📖','','📗','','📙','','📓','','📇','️',
  '📅','','🗓️','⏰','⌚','⏳','⌛',
  '💼','🧰','','🔨','️','🪛','🪚','🪓','⛏️','🔩',
  '🧲','🪜','','🛠️','🧯','🪣','🧹','🧺','🧴','🧼',
  '🪥','','🔑','️','🔒','','🔐','','🪢',
  '💰','💵','💴','💶','💷','💳','🪙','💎','🏧','🧾',
  '🏷️','🛒','️','💸','💲','💹','','🏬','','🏦',
  '🏠','🏡','🏢','🚪','🪟','️','🪑','️','🚿','🛁',
  '🚽','🪞','️','🪴','️','🥄','🍴','','☕','',
  '🍳',
  '💊','💉','🩺','🩹','','🔬','','🧪','','🧮',
  '🧠','','🩻','','🦽','','⚕️',
  '🚗','','🚙','','🚎','','🚑','','🚚','',
  '🚜','️','🛵','🚲','🛴','','🚆','','🚉','',
  '','🚋','','🚄','','🚈','','🚊','️','🛫',
  '🛬','','🛸','','⛵','🚤','️','🚢','️','⚓',
  '🛟','️','🧭','️','🛤️','⛽','','🚧','️',
  '','🍏','','🍊','','🍌','','🍇','','🫐',
  '🍒','🍑','','🍍','','🥝','','🥑','','🥕',
  '🌽','','🍠','','🧄','','🥐','','🥨','',
  '🥚','🍳','🍗','🍖','🍔','','🍕','','🌮','',
  '🥪','🥗','🍝','🍜','','🍛','','🍤','','🍙',
  '🍱','🥟','🍰','','🧁','','🍪','','🍬','',
  '🍿','🍯','🥜','☕','','🧃','','🧋','',
  '','🎤','️','🎸','','🥁','','🎻','','🪕',
  '🎼','🎵','','🎬','️','🎭','','🖌️','️','🧩',
  '🎮','️','🎲','♟️','🎯','🎪','','🎢','','🎫',
  '🎟️',
  '🎈','','🎂','','🧁','','🎊','','🥳','',
  '','🎆','','🧨','','💝','','🥇','','🥉',
  '🏅','️','👑',
  '⚽','🏀','🏈','⚾','','🎾','','🏉','','🎱',
  '🏓','🏸','','🏑','','🏏','','🥋','','🏹',
  '🎣','🤿','️','','⛹️','🤾','🏊','','🏃','',
  '',
  '🌱','🌿','☘️','🍀','','🌲','','🌵','','🌻',
  '🌹','🌷','','🌸','','🪻','','🍁','','🍃',
  '🌍','🌎','','🌙','️','🌞','🌝','','⭐','🌈',
  '☁️','⛅','🌤️','🌧️','⛈️','🌩️','🌨️','❄️','🌪️',
  '🌊','','💦','','🏔️','🗻','🏝️','🏜️','🏕️',
  '🏞️','🏖️',
  '🐶','🐱','🐭','','🐰','','🐻','','🐨','',
  '🦁','🐮','🐷','','🐵','','🙉','','🐔','',
  '','🐤','','🦅','','🦇','','🐗','','🦄',
  '🐝','🦋','','🐞','','🕷️','','🐍','','🐙',
  '🦑','','🐠','','🐬','','🐋','','🐊','',
  '','🐘','','🦛','','🐫','','🦥','','🦫',
  '🏥','','🏨','','⛪','','🕍','️','🛕','️',
  '🗼','🗽','🗿','','🏯','','🏟️',
];

const List<String> _flags = [
  '🇦🇱','🇦🇩','🇦🇹','🇧🇾','🇧🇪','🇧🇦','🇧🇬','🇷','🇨🇾','🇨🇿',
  '🇩🇰','🇪🇪','🇫🇮','🇫🇷','🇩🇪','🇬🇷','🇺','🇮🇸','🇮🇪','🇮🇹',
  '🇽🇰','🇱🇻','🇱🇮','🇱','🇱','🇲🇹','🇲🇩','🇲','🇲🇪','🇳🇱',
  '🇲🇰','🇳🇴','🇵🇱','🇵🇹','🇷🇴','🇷🇺','🇸🇲','🇷🇸','🇸🇰','🇸🇮',
  '🇪🇸','🇸🇪','🇨🇭','🇺🇦','🇬🇧','🇻🇦',
  '🇩','🇦','🇧🇯','🇧🇼','🇧🇫','🇧🇮','🇻','🇨🇲','🇨🇫','🇹🇩',
  '🇰🇲','🇨🇬','🇨🇩','🇨🇮','🇩🇯','🇪🇬','🇬🇶','🇪🇷','🇸','🇪🇹',
  '🇬🇦','🇬🇲','🇬🇭','🇬🇳','🇬🇼','🇰🇪','🇱🇸','🇱🇷','🇱🇾','🇲🇬',
  '🇲','🇲🇱','🇲🇷','🇲🇺','🇲','🇲🇿','🇳🇦','🇳🇪','🇳🇬','🇷🇼',
  '🇸🇹','🇸🇳','🇸🇨','🇸🇱','🇸🇴','🇿🇦','🇸🇸','🇸🇩','🇹🇿','🇹🇬',
  '🇹🇳','🇺🇬','🇿🇲','🇿🇼',
  '🇦🇬','🇧🇸','🇧🇧','🇧🇿','🇨🇦','🇨🇷','🇨🇺','🇩🇲','🇩🇴','🇸🇻',
  '🇬🇩','🇬🇹','🇭🇹','🇭🇳','🇯🇲','🇲🇽','🇳🇮','🇵🇦','🇰🇳','🇱',
  '🇻🇨','🇹🇹','🇺🇸',
  '🇦🇷','🇧🇴','🇧','🇨🇱','🇨🇴','🇪🇨','🇬🇾','🇵🇾','🇵🇪','🇷',
  '🇺🇾','🇻🇪',
  '🇦🇫','🇦🇲','🇦🇿','🇧🇭','🇧🇩','🇧','🇧🇳','🇰🇭','🇨🇳','🇬🇪',
  '🇮🇳','🇮🇩','🇮🇷','🇮🇶','🇮','🇯🇵','🇯🇴','🇰🇿','🇰🇼','🇰🇬',
  '🇱🇦','🇱🇧','🇲🇾','🇲🇻','🇲🇳','🇲🇲','🇳🇵','🇰🇵','🇴🇲','🇵🇰',
  '🇵🇸','🇵🇭','🇶🇦','🇸🇦','🇸🇬','🇰🇷','🇱🇰','🇸🇾','🇹🇯','🇹🇭',
  '🇹🇱','🇹🇷','🇹🇲','🇦🇪','🇺🇿','🇻🇳','🇾🇪',
  '🇦🇺','🇫🇯','🇰🇮','🇲🇭','🇫🇲','🇳','🇳🇿','🇵🇼','🇵🇬','🇼🇸',
  '🇸🇧','🇹🇴','🇹','🇻🇺',
  '🇦🇽','🇦🇸','🇦🇼','🇧🇲','🇧🇶','🇨🇽','🇨🇨','🇨🇰','🇨🇼','🇫🇴',
  '🇬🇮','🇬🇱','🇬🇵','🇬🇺','🇭🇰','🇮🇲','🇯🇪','🇯🇲','🇰🇾','🇲🇴',
  '🇲🇶','🇸','🇳🇨','🇳🇫','🇵🇫','🇵🇷','🇷🇪','🇸🇽','🇹🇨','🇻🇬',
  '🇻🇮',
];

// ============================================================================
// TYPES DE RÉACTIONS
// ============================================================================
const List<_ReactionType> _reactionTypes = [
  _ReactionType(emoji: '❤️', label: 'J\'adore'),
  _ReactionType(emoji: '😂', label: 'Drôle'),
  _ReactionType(emoji: '😮', label: 'Surpris'),
  _ReactionType(emoji: '😢', label: 'Triste'),
  _ReactionType(emoji: '😡', label: 'En colère'),
  _ReactionType(emoji: '👍', label: 'Approuve'),
];

class _ReactionType {
  final String emoji;
  final String label;
  const _ReactionType({required this.emoji, required this.label});
}

// ============================================================================
// COMPOSANT PRINCIPAL
// ============================================================================
class CommentsPage extends ConsumerStatefulWidget {
  final String postId;
  final String currentProfileId;

  const CommentsPage({super.key, required this.postId, required this.currentProfileId});

  @override
  ConsumerState<CommentsPage> createState() => _CommentsPageState();
}

class _CommentsPageState extends ConsumerState<CommentsPage> {
  final TextEditingController _controller = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  NetworkPost? _post;
  bool _isLoadingPost = true;
  bool _isSubmitting = false;
  String? _replyingTo;
  String? _replyingToName;
  String _searchQuery = '';
  String _sortMode = 'recent'; // 🆕 recent | top

  final Set<String> _expandedComments = {};
  final Map<String, String> _localReactions = {}; // 🆕 réactions persistées localement

  Uint8List? _imageBytes;
  Uint8List? _audioBytes;
  String? _localAudioPath;

  final AudioRecorder _audioRecorder = AudioRecorder();
  Timer? _recordTimer;
  Timer? _rateTicker; // 🆕 countdown auto
  int _recordDuration = 0;
  bool _isRecording = false;

  bool _showStickers = false;
  bool _showSearch = false;

  DateTime? _lastCommentTime;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
    _searchController.addListener(_onSearchChanged);
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 400) {
        ref.read(commentsProvider(widget.postId).notifier).loadMore();
      }
    });
    _loadPost();
    _loadDraft();
    _loadReactions();
    _loadLastCommentTime().then((_) => _tickRateLimit());
  }

  @override
  void dispose() {
    _saveDraft();
    _recordTimer?.cancel();
    _rateTicker?.cancel();
    _audioRecorder.dispose();
    _controller.removeListener(_onTextChanged);
    _searchController.removeListener(_onSearchChanged);
    _controller.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() => setState(() {});

  void _onSearchChanged() {
    setState(() => _searchQuery = _searchController.text.trim().toLowerCase());
  }

  // 🍞 Toast pill flottant — identique à _toast du HUB.
  void _toast(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? _Ui.live : const Color(0xFF111111),
        shape: const StadiumBorder(),
        content: Text(message, style: const TextStyle(color: Colors.white)),
      ));
  }

  // 📝 BROUILLONS
  Future<void> _saveDraft() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('draft_${widget.postId}', text);
  }

  Future<void> _loadDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final draft = prefs.getString('draft_${widget.postId}');
    if (draft != null && draft.isNotEmpty) {
      _controller.text = draft;
    }
  }

  Future<void> _clearDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('draft_${widget.postId}');
  }

  // 🆕 RÉACTIONS LOCALES (en attendant le backend addReaction)
  Future<void> _loadReactions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('reactions_${widget.postId}');
    if (raw == null) return;
    try {
      final m = jsonDecode(raw) as Map;
      if (mounted) {
        setState(() => _localReactions.addAll(m.map((k, v) => MapEntry('$k', '$v'))));
      }
    } catch (_) {}
  }

  Future<void> _saveReactions() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('reactions_${widget.postId}', jsonEncode(_localReactions));
  }

  void _setReaction(Comment c, String emoji) {
    final removing = _localReactions[c.id] == emoji;
    setState(() {
      if (removing) {
        _localReactions.remove(c.id);
      } else {
        _localReactions[c.id] = emoji;
      }
    });
    _saveReactions();
    HapticFeedback.selectionClick();
    _toast(removing ? 'Réaction retirée' : 'Réaction $emoji ajoutée');
  }

  // ⏱️ RATE LIMITING + 🆕 ticker 1 s
  Future<void> _loadLastCommentTime() async {
    final prefs = await SharedPreferences.getInstance();
    final timestamp = prefs.getInt('last_comment_${widget.postId}');
    if (timestamp != null) {
      _lastCommentTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
    }
  }

  Future<void> _saveLastCommentTime() async {
    final now = DateTime.now();
    _lastCommentTime = now;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('last_comment_${widget.postId}', now.millisecondsSinceEpoch);
  }

  bool _canComment() {
    if (_lastCommentTime == null) return true;
    return DateTime.now().difference(_lastCommentTime!).inSeconds >= _CommentValidators.rateLimitSeconds;
  }

  int _secondsUntilCanComment() {
    if (_lastCommentTime == null) return 0;
    final s = DateTime.now().difference(_lastCommentTime!).inSeconds;
    return (_CommentValidators.rateLimitSeconds - s).clamp(0, _CommentValidators.rateLimitSeconds);
  }

  void _tickRateLimit() {
    _rateTicker?.cancel();
    if (_canComment()) {
      if (mounted) setState(() {});
      return;
    }
    _rateTicker = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {});
      if (_canComment()) t.cancel();
    });
  }

  Future<void> _loadPost() async {
    try {
      final p = await ref.read(networkServiceProvider).getPostById(widget.postId);
      if (mounted) setState(() { _post = p; _isLoadingPost = false; });
    } catch (e) {
      debugPrint('[Comments] Load post error: $e');
      if (mounted) setState(() => _isLoadingPost = false);
    }
  }

  // 🪟 Dialogs neutres HUB
  Future<bool> _checkPermissionWithDisclosure(Permission permission, String explanation) async {
    if (kIsWeb) return true;
    var status = await permission.status;
    if (status.isGranted) return true;

    if (status.isPermanentlyDenied) {
      if (!mounted) return false;
      final openSettings = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: _Ui.bg(ctx),
          surfaceTintColor: _Ui.bg(ctx),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: _Ui.line(ctx))),
          title: Text('Permission requise', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _Ui.text(ctx))),
          content: Text('Vous avez précédemment refusé cette permission. Veuillez l\'activer dans les paramètres.', style: TextStyle(fontSize: 13, height: 1.4, color: _Ui.grey(ctx))),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Annuler', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _Ui.grey(ctx)))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: _Ui.text(ctx), foregroundColor: _Ui.bg(ctx), elevation: 0, shape: const StadiumBorder()),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Paramètres', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      );
      if (openSettings == true) await openAppSettings();
      return false;
    }

    if (!mounted) return false;

    bool? userAgreed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: _Ui.bg(context),
        surfaceTintColor: _Ui.bg(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: _Ui.line(context))),
        title: Row(
          children: [
            Icon(Icons.privacy_tip_outlined, color: _Ui.text(context), size: 24),
            const SizedBox(width: 10),
            Text('Autorisation requise', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _Ui.text(context))),
          ],
        ),
        content: Text(explanation, style: TextStyle(fontSize: 13, height: 1.4, color: _Ui.grey(context))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text('Annuler', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _Ui.grey(context)))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _Ui.text(context), foregroundColor: _Ui.bg(context), elevation: 0, shape: const StadiumBorder(), padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10)),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Compris', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );

    if (userAgreed != true) return false;
    var newStatus = await permission.request();
    return newStatus.isGranted;
  }

  // ─── AUDIO ───
  Future<void> _startRecording() async {
    final hasPerm = await _checkPermissionWithDisclosure(
      Permission.microphone,
      "Pour enregistrer un commentaire vocal, THIX ID a besoin d'accéder à votre microphone.",
    );
    if (!hasPerm) return;

    try {
      String path = '';
      if (!kIsWeb) {
        final dir = await getTemporaryDirectory();
        path = p.join(dir.path, 'comment_audio_${DateTime.now().millisecondsSinceEpoch}.m4a');
      }

      await _audioRecorder.start(const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 128000), path: path);

      setState(() {
        _isRecording = true;
        _recordDuration = 0;
        _audioBytes = null;
        _localAudioPath = null;
        _showStickers = false;
      });

      _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return;
        setState(() => _recordDuration++);
        if (_recordDuration >= _CommentValidators.maxAudioDurationSeconds) {
          _stopRecording();
          _toast('Durée maximale atteinte (${_CommentValidators.maxAudioDurationSeconds}s)');
        }
      });
    } catch (e) {
      debugPrint('[Comments] Record error: $e');
      if (mounted) _toast('Erreur lors du démarrage du micro', error: true);
    }
  }

  Future<void> _stopRecording() async {
    _recordTimer?.cancel();
    try {
      final path = await _audioRecorder.stop();
      if (mounted) setState(() => _isRecording = false);
      if (path != null) {
        Uint8List bytes;
        if (kIsWeb) {
          final response = await http.get(Uri.parse(path));
          bytes = response.bodyBytes;
        } else {
          final file = XFile(path);
          bytes = await file.readAsBytes();
        }
        if (mounted) {
          setState(() {
            _audioBytes = bytes;
            _localAudioPath = path;
          });
        }
      }
    } catch (e) {
      debugPrint('[Comments] Stop record error: $e');
    }
  }

  Future<void> _pickImage() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
    if (result != null && result.files.isNotEmpty) {
      final file = result.files.first;
      if (file.bytes == null) return;
      if (file.bytes!.length > _CommentValidators.maxImageSizeMB * 1024 * 1024) {
        if (mounted) _toast('Image trop volumineuse (max ${_CommentValidators.maxImageSizeMB}MB)', error: true);
        return;
      }
      setState(() {
        _imageBytes = file.bytes;
        _showStickers = false;
      });
      HapticFeedback.lightImpact();
    }
  }

  // ─── SOUMISSION ───
  Future<void> _submitComment({String? parentId}) async {
    if (!_canComment()) {
      _toast('Veuillez patienter ${_secondsUntilCanComment()}s avant de commenter à nouveau');
      return;
    }

    final text = _controller.text.trim();
    if (text.isEmpty && _audioBytes == null && _imageBytes == null) return;
    if (_isSubmitting) return;

    setState(() => _isSubmitting = true);
    try {
      final ns = ref.read(networkServiceProvider);
      String? audioUrl;
      String? imageUrl;

      if (_audioBytes != null && _audioBytes!.isNotEmpty) {
        audioUrl = await ns.uploadAudioBytes(_audioBytes!);
      }

      if (_imageBytes != null && _imageBytes!.isNotEmpty) {
        imageUrl = await ns.uploadImageBytes(_imageBytes!, fileExtension: 'jpg', bucket: 'post_images');
      }

      String finalContent = _CommentValidators.sanitize(text, maxLength: _CommentValidators.maxCommentLength);
      if (finalContent.isEmpty) {
        if (audioUrl != null) finalContent = '🎤 Note vocale';
        else if (imageUrl != null) finalContent = '📷 Photo';
      }

      await ns.addComment(
        widget.postId,
        finalContent,
        parentId: parentId ?? _replyingTo,
        audioUrl: audioUrl,
        imageUrl: imageUrl,
      );

      if (_replyingTo != null) {
        _expandedComments.add(_replyingTo!);
      }

      ref.invalidate(commentsProvider(widget.postId));

      await _saveLastCommentTime();
      _tickRateLimit();
      await _clearDraft();

      setState(() {
        _controller.clear();
        _audioBytes = null;
        _localAudioPath = null;
        _imageBytes = null;
        _showStickers = false;
      });
      _clearReply();
      _scrollController.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);

      HapticFeedback.mediumImpact();
    } catch (e) {
      debugPrint('[Comments] Submit error: $e');
      if (mounted) _toast('Erreur : $e', error: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _clearReply() => setState(() { _replyingTo = null; _replyingToName = null; });

  void _startReply(String userName, String commentId) {
    setState(() { _replyingTo = commentId; _replyingToName = userName; });
    _focusNode.requestFocus();
    HapticFeedback.selectionClick();
  }

  Future<void> _toggleLikeComment(Comment comment) async {
    final oldLiked = comment.isLiked;
    final oldCount = comment.likesCount;
    setState(() {
      comment.isLiked = !oldLiked;
      comment.likesCount = oldLiked ? oldCount - 1 : oldCount + 1;
    });
    HapticFeedback.selectionClick();
    try {
      if (comment.isLiked) {
        await ref.read(networkServiceProvider).likeComment(comment.id);
      } else {
        await ref.read(networkServiceProvider).unlikeComment(comment.id);
      }
    } catch (_) {
      setState(() {
        comment.isLiked = oldLiked;
        comment.likesCount = oldCount;
      });
    }
  }

  // ─── MENU 3 POINTS — sheet neutre HUB ───
  void _showCommentActions(Comment comment, String currentUserId) async {
    FocusScope.of(context).unfocus();
    final isOwnComment = comment.userId == currentUserId;
    final isPostOwner = _post?.userId == currentUserId;
    final canDelete = isOwnComment || isPostOwner;
    final canPin = isPostOwner;

    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: _Ui.bg(context),
      surfaceTintColor: _Ui.bg(context),
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: _Ui.line(context)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                width: 36,
                height: 4,
                decoration: BoxDecoration(color: _Ui.line(context), borderRadius: BorderRadius.circular(4)),
              ),
              ListTile(
                leading: Icon(Icons.reply_rounded, color: _Ui.text(context)),
                title: Text('Répondre', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _Ui.text(context))),
                onTap: () => Navigator.pop(context, 'reply'),
              ),
              ListTile(
                leading: Icon(Icons.copy_rounded, color: _Ui.text(context)),
                title: Text('Copier le texte', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _Ui.text(context))),
                onTap: () => Navigator.pop(context, 'copy'),
              ),
              ListTile(
                leading: Icon(Icons.share_rounded, color: _Ui.text(context)),
                title: Text('Partager le commentaire', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _Ui.text(context))),
                onTap: () => Navigator.pop(context, 'share'),
              ),
              if (isOwnComment && (comment.audioUrl == null || comment.audioUrl!.isEmpty))
                ListTile(
                  leading: Icon(Icons.edit_rounded, color: _Ui.text(context)),
                  title: Text('Modifier', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _Ui.text(context))),
                  onTap: () => Navigator.pop(context, 'edit'),
                ),
              if (canPin)
                ListTile(
                  leading: Icon(comment.isPinned ? Icons.push_pin_outlined : Icons.push_pin_rounded, color: _kGold),
                  title: Text(comment.isPinned ? 'Désépingler' : 'Épingler',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _kGold)),
                  onTap: () => Navigator.pop(context, 'pin'),
                ),
              if (canDelete)
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded, color: _Ui.live),
                  title: const Text('Supprimer', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _Ui.live)),
                  onTap: () => Navigator.pop(context, 'delete'),
                ),
              if (!isOwnComment)
                ListTile(
                  leading: const Icon(Icons.flag_outlined, color: _kGold),
                  title: const Text('Signaler', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _kGold)),
                  onTap: () => Navigator.pop(context, 'report'),
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );

    if (!mounted) return;

    switch (action) {
      case 'reply':
        _startReply(comment.userName, comment.parentId ?? comment.id);
        break;
      case 'copy':
        await Clipboard.setData(ClipboardData(text: comment.content));
        if (mounted) _toast('Texte copié');
        break;
      case 'share':
        _shareComment(comment);
        break;
      case 'edit':
        _editComment(comment);
        break;
      case 'pin':
        _togglePinComment(comment);
        break;
      case 'delete':
        _confirmDelete(comment);
        break;
      case 'report':
        _showReportDialog(comment);
        break;
    }
  }

  Future<void> _togglePinComment(Comment comment) async {
    try {
      final newPinned = !comment.isPinned;
      await Supabase.instance.client.from('comments').update({'is_pinned': newPinned}).eq('id', comment.id);
      ref.invalidate(commentsProvider(widget.postId));
      if (mounted) _toast(newPinned ? 'Commentaire épinglé' : 'Commentaire désépinglé');
    } catch (e) {
      debugPrint('[Comments] Pin error: $e');
      if (mounted) _toast('Erreur : $e', error: true);
    }
  }

  // 🆕 Lien https (cohérent avec le partage de post du HUB)
  void _shareComment(Comment comment) async {
    final link = 'https://thix.id/network/post/${widget.postId}?comment=${comment.id}';
    await Clipboard.setData(ClipboardData(text: link));
    if (mounted) _toast('Lien du commentaire copié');
  }

  void _editComment(Comment comment) async {
    final ctrl = TextEditingController(text: comment.content);
    final newContent = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: _Ui.bg(c),
        surfaceTintColor: _Ui.bg(c),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: _Ui.line(c))),
        title: Text('Modifier le commentaire', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _Ui.text(c))),
        content: TextField(
          controller: ctrl,
          maxLines: 4,
          maxLength: _CommentValidators.maxCommentLength,
          cursorColor: _Ui.text(c),
          style: TextStyle(fontSize: 13.5, color: _Ui.text(c)),
          decoration: InputDecoration(
            filled: true,
            fillColor: _Ui.soft(c),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            counterText: '',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text('Annuler', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _Ui.grey(c)))),
          ElevatedButton(
            onPressed: () => Navigator.pop(c, ctrl.text),
            style: ElevatedButton.styleFrom(backgroundColor: _Ui.text(c), foregroundColor: _Ui.bg(c), elevation: 0, shape: const StadiumBorder()),
            child: const Text('Enregistrer', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    ctrl.dispose();

    if (newContent != null && newContent.trim().isNotEmpty && newContent != comment.content) {
      try {
        await Supabase.instance.client
            .from('comments')
            .update({'content': _CommentValidators.sanitize(newContent, maxLength: _CommentValidators.maxCommentLength)})
            .eq('id', comment.id);
        ref.invalidate(commentsProvider(widget.postId));
        if (mounted) _toast('Commentaire modifié');
      } catch (e) {
        debugPrint('[Comments] Edit error: $e');
        if (mounted) _toast('Erreur : $e', error: true);
      }
    }
  }

  void _confirmDelete(Comment comment) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _Ui.bg(ctx),
        surfaceTintColor: _Ui.bg(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: _Ui.line(ctx))),
        title: const Text('Supprimer ?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _Ui.live)),
        content: Text('Ce commentaire sera définitivement supprimé.', style: TextStyle(fontSize: 13, height: 1.4, color: _Ui.grey(ctx))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Annuler', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _Ui.grey(ctx)))),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: _Ui.live, foregroundColor: Colors.white, elevation: 0, shape: const StadiumBorder()),
            child: const Text('Supprimer', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await Supabase.instance.client.from('comments').delete().eq('id', comment.id);
        ref.invalidate(commentsProvider(widget.postId));
        if (mounted) _toast('Commentaire supprimé');
      } catch (e) {
        debugPrint('[Comments] Delete error: $e');
        if (mounted) _toast('Erreur : $e', error: true);
      }
    }
  }

  Future<void> _showReportDialog(Comment comment) async {
    const reasons = ['Spam ou publicité', 'Contenu inapproprié', 'Harcèlement', 'Désinformation', 'Autre'];
    String? selectedReason;
    final detailsController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: _Ui.bg(ctx),
          surfaceTintColor: _Ui.bg(ctx),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: _Ui.line(ctx))),
          title: Row(
            children: [
              const Icon(Icons.flag_outlined, color: _kGold, size: 22),
              const SizedBox(width: 8),
              Text('Signaler ce commentaire', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _Ui.text(ctx))),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pourquoi signalez-vous ce commentaire ?', style: TextStyle(fontSize: 13, color: _Ui.grey(ctx))),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: _Ui.soft(ctx),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _Ui.line(ctx)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedReason,
                      isExpanded: true,
                      dropdownColor: _Ui.bg(ctx),
                      hint: Text('Choisir un motif', style: TextStyle(fontSize: 13, color: _Ui.grey(ctx))),
                      style: TextStyle(fontSize: 13.5, color: _Ui.text(ctx)),
                      items: reasons.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                      onChanged: (v) => setDialogState(() => selectedReason = v),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: detailsController,
                  maxLines: 3,
                  maxLength: 300,
                  cursorColor: _Ui.text(ctx),
                  style: TextStyle(fontSize: 13.5, color: _Ui.text(ctx)),
                  decoration: InputDecoration(
                    hintText: 'Détails (optionnel)',
                    hintStyle: TextStyle(fontSize: 13, color: _Ui.grey(ctx)),
                    filled: true,
                    fillColor: _Ui.soft(ctx),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    counterText: '',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Annuler', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _Ui.grey(ctx)))),
            ElevatedButton(
              onPressed: selectedReason == null ? null : () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: _Ui.text(ctx),
                foregroundColor: _Ui.bg(ctx),
                disabledBackgroundColor: _Ui.soft(ctx),
                disabledForegroundColor: _Ui.grey(ctx),
                elevation: 0,
                shape: const StadiumBorder(),
              ),
              child: const Text('Signaler', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
    detailsController.dispose();

    if (confirmed != true || selectedReason == null) return;

    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;

    try {
      await Supabase.instance.client.from('comment_reports').insert({
        'comment_id': comment.id,
        'reporter_id': uid,
        'reason': selectedReason,
        'details': _CommentValidators.sanitize(detailsController.text.trim(), maxLength: 300),
      });
      if (mounted) _toast('Signalement envoyé');
    } catch (e) {
      debugPrint('[Comments] Report error: $e');
      final msg = e.toString().contains('duplicate') ? 'Déjà signalé' : 'Erreur';
      if (mounted) _toast(msg, error: true);
    }
  }

  void _insertSticker(String sticker) {
    final text = _controller.text;
    final sel = _controller.selection;
    if (!sel.isValid) {
      _controller.text = '$text$sticker';
      _controller.selection = TextSelection.collapsed(offset: _controller.text.length);
    } else {
      final newText = text.replaceRange(sel.start, sel.end, sticker);
      _controller.text = newText;
      _controller.selection = TextSelection.collapsed(offset: sel.start + sticker.length);
    }
    HapticFeedback.selectionClick();
  }

  // 🎯 RÉACTIONS — sheet neutre + persistance locale
  Future<void> _showReactionPicker(Comment comment) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: _Ui.bg(context),
      surfaceTintColor: _Ui.bg(context),
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: _Ui.line(context)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: _reactionTypes.map((reaction) {
                final active = _localReactions[comment.id] == reaction.emoji;
                return GestureDetector(
                  onTap: () => Navigator.pop(context, reaction.emoji),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: active ? _Ui.text(context).withValues(alpha: 0.08) : _Ui.soft(context),
                          shape: BoxShape.circle,
                          border: active ? Border.all(color: _Ui.text(context), width: 1.6) : null,
                        ),
                        child: Center(child: Text(reaction.emoji, style: const TextStyle(fontSize: 30))),
                      ),
                      const SizedBox(height: 8),
                      Text(reaction.label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _Ui.grey(context))),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        );
      },
    );

    if (selected != null) {
      _setReaction(comment, selected);
    }
  }
  // ════════════════════════════════════════════════════════════════════════
  // BUILD — charte HUB
  // ════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final commentsAsync = ref.watch(commentsProvider(widget.postId));
    final currentUserId = ref.watch(authControllerProvider).value?.id ?? widget.currentProfileId;
    final count = commentsAsync.valueOrNull?.length ?? 0;

    return Scaffold(
      backgroundColor: _Ui.bg(context),
      appBar: AppBar(
        title: Text('Commentaires', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: _Ui.text(context))),
        backgroundColor: _Ui.bg(context),
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(bottom: BorderSide(color: _Ui.line(context))),
        iconTheme: IconThemeData(color: _Ui.text(context)),
        actions: [
          IconButton(
            onPressed: () => setState(() => _showSearch = !_showSearch),
            icon: Icon(_showSearch ? Icons.close_rounded : Icons.search_rounded,
                color: _showSearch ? _Ui.text(context) : _Ui.grey(context)),
          ),
          IconButton(
            onPressed: () => ref.invalidate(commentsProvider(widget.postId)),
            icon: Icon(Icons.refresh_rounded, color: _Ui.grey(context)),
          ),
        ],
      ),
      body: _isLoadingPost && _post == null
          ? Center(child: CircularProgressIndicator(strokeWidth: 2.5, color: _Ui.text(context)))
          : Column(
              children: [
                if (_showSearch)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _Ui.bg(context),
                      border: Border(bottom: BorderSide(color: _Ui.line(context))),
                    ),
                    child: TextField(
                      controller: _searchController,
                      autofocus: true,
                      cursorColor: _Ui.text(context),
                      style: TextStyle(fontSize: 13.5, color: _Ui.text(context)),
                      decoration: InputDecoration(
                        hintText: 'Rechercher dans les commentaires...',
                        hintStyle: TextStyle(fontSize: 13, color: _Ui.grey(context)),
                        prefixIcon: Icon(Icons.search_rounded, color: _Ui.grey(context), size: 20),
                        filled: true,
                        fillColor: _Ui.soft(context),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      ),
                    ),
                  ),

                // 🆕 Barre d'outils : compteur + tri
                _buildToolbar(count),

                Expanded(
                  child: RefreshIndicator(
                    color: _Ui.text(context),
                    backgroundColor: _Ui.bg(context),
                    onRefresh: () async {
                      await _loadPost();
                      ref.invalidate(commentsProvider(widget.postId));
                    },
                    child: CustomScrollView(
                      controller: _scrollController,
                      slivers: [
                        if (_post != null)
                          SliverToBoxAdapter(
                            child: PostCard(
                              post: _post!,
                              currentProfileId: widget.currentProfileId,
                              onTap: () {},
                              onRefresh: _loadPost,
                            ),
                          ),
                        commentsAsync.when(
                          loading: () => SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.all(40),
                              child: Center(child: CircularProgressIndicator(strokeWidth: 2.5, color: _Ui.text(context))),
                            ),
                          ),
                          error: (e, _) => SliverToBoxAdapter(
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Text('Erreur: $e', style: const TextStyle(fontSize: 13, color: _Ui.live)),
                              ),
                            ),
                          ),
                          data: (comments) {
                            var filteredComments = List<Comment>.from(comments);
                            if (_searchQuery.isNotEmpty) {
                              filteredComments = filteredComments.where((c) {
                                return c.content.toLowerCase().contains(_searchQuery) ||
                                    c.userName.toLowerCase().contains(_searchQuery);
                              }).toList();
                            }

                            // 📌 Épinglés d'abord, puis tri choisi
                            filteredComments.sort((a, b) {
                              if (a.isPinned && !b.isPinned) return -1;
                              if (!a.isPinned && b.isPinned) return 1;
                              if (_sortMode == 'top') {
                                final c = b.likesCount.compareTo(a.likesCount);
                                if (c != 0) return c;
                              }
                              return b.createdAt.compareTo(a.createdAt);
                            });

                            if (filteredComments.isEmpty) {
                              return SliverFillRemaining(
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.comment_outlined, size: 60, color: _Ui.grey(context)),
                                      const SizedBox(height: 12),
                                      Text(
                                        _searchQuery.isNotEmpty
                                            ? 'Aucun résultat pour "$_searchQuery"'
                                            : 'Soyez le premier à commenter !',
                                        style: TextStyle(fontSize: 13, color: _Ui.grey(context)),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }

                            return SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) => _buildCommentThread(filteredComments[index], currentUserId, depth: 0),
                                childCount: filteredComments.length,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                _buildInputBar(),
                if (_showStickers) _buildStickerPicker(),
              ],
            ),
    );
  }

  // 🆕 Compteur + pilules de tri (noir/blanc inversé comme le HUB)
  Widget _buildToolbar(int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: _Ui.bg(context),
        border: Border(bottom: BorderSide(color: _Ui.line(context))),
      ),
      child: Row(
        children: [
          Text('$count commentaire${count > 1 ? 's' : ''}',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _Ui.grey(context))),
          const Spacer(),
          _sortPill('recent', 'Récents'),
          const SizedBox(width: 6),
          _sortPill('top', 'Populaires'),
        ],
      ),
    );
  }

  Widget _sortPill(String mode, String label) {
    final sel = _sortMode == mode;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _sortMode = mode);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: sel ? _Ui.text(context) : _Ui.bg(context),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: sel ? _Ui.text(context) : _Ui.line(context)),
        ),
        child: Text(label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: sel ? FontWeight.w800 : FontWeight.w600,
              color: sel ? _Ui.bg(context) : _Ui.grey(context),
            )),
      ),
    );
  }

  // ─── THREAD IMBRIQUÉ ───
  Widget _buildCommentThread(Comment comment, String? currentUserId, {int depth = 0}) {
    final hasReplies = comment.replies.isNotEmpty;
    final isExpanded = _expandedComments.contains(comment.id);

    List<Widget> threadChildren = [
      _CommentBubble(
        comment: comment,
        currentUserId: currentUserId,
        isReply: depth > 0,
        depth: depth,
        isLastReply: !hasReplies,
        reaction: _localReactions[comment.id],
        onLongPress: () => _showCommentActions(comment, currentUserId ?? ''),
        onMenuTap: () => _showCommentActions(comment, currentUserId ?? ''),
        onLike: () => _toggleLikeComment(comment),
        onReply: () => _startReply(comment.userName, comment.id),
        onReact: () => _showReactionPicker(comment),
      ),
    ];

    if (hasReplies) {
      if (!isExpanded && comment.replies.length > 1) {
        final hiddenCount = comment.replies.length - 1;
        threadChildren.add(_buildViewMoreRepliesBtn(comment, hiddenCount, depth));
        final lastReply = comment.replies.last;
        threadChildren.add(
          _CommentBubble(
            comment: lastReply,
            currentUserId: currentUserId,
            isReply: true,
            depth: depth + 1,
            isLastReply: true,
            reaction: _localReactions[lastReply.id],
            onLongPress: () => _showCommentActions(lastReply, currentUserId ?? ''),
            onMenuTap: () => _showCommentActions(lastReply, currentUserId ?? ''),
            onLike: () => _toggleLikeComment(lastReply),
            onReply: () => _startReply(lastReply.userName, lastReply.parentId ?? lastReply.id),
            onReact: () => _showReactionPicker(lastReply),
          ),
        );
      } else {
        for (int i = 0; i < comment.replies.length; i++) {
          final reply = comment.replies[i];
          threadChildren.add(
            _CommentBubble(
              comment: reply,
              currentUserId: currentUserId,
              isReply: true,
              depth: depth + 1,
              isLastReply: i == comment.replies.length - 1,
              reaction: _localReactions[reply.id],
              onLongPress: () => _showCommentActions(reply, currentUserId ?? ''),
              onMenuTap: () => _showCommentActions(reply, currentUserId ?? ''),
              onLike: () => _toggleLikeComment(reply),
              onReply: () => _startReply(reply.userName, reply.parentId ?? reply.id),
              onReact: () => _showReactionPicker(reply),
            ),
          );
        }
      }
    }

    return Padding(
      padding: EdgeInsets.only(left: depth > 0 ? (depth * 24.0).clamp(0.0, 72.0) : 0.0, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: threadChildren,
      ),
    );
  }

  Widget _buildViewMoreRepliesBtn(Comment comment, int hiddenCount, int depth) {
    return Padding(
      padding: EdgeInsets.only(left: 52 + (depth > 0 ? 8.0 : 0.0), top: 4, bottom: 4),
      child: GestureDetector(
        onTap: () {
          setState(() { _expandedComments.add(comment.id); });
          HapticFeedback.selectionClick();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _Ui.soft(context),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: _Ui.line(context)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.expand_more_rounded, size: 16, color: _Ui.text(context)),
              const SizedBox(width: 6),
              Text(
                'Voir les $hiddenCount réponse${hiddenCount > 1 ? 's' : ''} précédente${hiddenCount > 1 ? 's' : ''}',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _Ui.text(context)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── BARRE DE SAISIE EN VERRE DÉPOLI (comme _buildBottomNav) ───
  Widget _buildInputBar() {
    final hasTextOrImage = _controller.text.trim().isNotEmpty || _imageBytes != null;
    final canSubmit = _canComment();
    final len = _controller.text.length;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _Ui.bg(context).withValues(alpha: 0.82),
            border: Border(top: BorderSide(color: _Ui.line(context))),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ⏱️ Rate limit (tint gold)
                if (!canSubmit)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _kGold.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: _kGold.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.timer_outlined, size: 14, color: _kGold),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Veuillez patienter ${_secondsUntilCanComment()}s avant de commenter',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _kGold),
                          ),
                        ),
                      ],
                    ),
                  ),

                if (_replyingTo != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _Ui.soft(context),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: _Ui.line(context)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.reply_rounded, size: 14, color: _Ui.text(context)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'En réponse à $_replyingToName',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: _Ui.text(context)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        InkWell(onTap: _clearReply, child: Icon(Icons.close, size: 16, color: _Ui.grey(context))),
                      ],
                    ),
                  ),

                if (_imageBytes != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(_imageBytes!, width: 50, height: 50, fit: BoxFit.cover),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.cancel, color: _Ui.live),
                          onPressed: () => setState(() => _imageBytes = null),
                        ),
                      ],
                    ),
                  ),

                if (_isRecording)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: _Ui.live.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _Ui.live.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.mic, color: _Ui.live, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Enregistrement... ${_recordDuration.toString().padLeft(2, '0')}s / ${_CommentValidators.maxAudioDurationSeconds}s',
                            style: const TextStyle(fontSize: 13, color: _Ui.live, fontWeight: FontWeight.w800),
                          ),
                        ),
                        GestureDetector(onTap: _stopRecording, child: const Icon(Icons.stop_circle_rounded, color: _Ui.live, size: 30)),
                      ],
                    ),
                  )
                else if (_localAudioPath != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: _Ui.bg(context),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _Ui.line(context)),
                    ),
                    child: Row(
                      children: [
                        Expanded(child: _CommentAudioPlayer(audioUrl: _localAudioPath!, isLocal: true)),
                        IconButton(
                          icon: Icon(Icons.delete_outline_rounded, color: _Ui.grey(context)),
                          onPressed: () => setState(() { _audioBytes = null; _localAudioPath = null; }),
                        ),
                        GestureDetector(
                          onTap: _isSubmitting || !canSubmit ? null : () => _submitComment(),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(color: _Ui.text(context), shape: BoxShape.circle),
                            child: _isSubmitting
                                ? Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: CircularProgressIndicator(strokeWidth: 2, color: _Ui.bg(context)),
                                  )
                                : Icon(Icons.send_rounded, color: _Ui.bg(context), size: 15),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // 🆕 Compteur de caractères près de la limite
                      if (len >= 1800)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4, right: 4),
                          child: Text('$len/${_CommentValidators.maxCommentLength}',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
                                  color: len >= _CommentValidators.maxCommentLength ? _Ui.live : _kGold)),
                        ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _inputCircle(Icons.camera_alt_rounded, _pickImage),
                          const SizedBox(width: 6),
                          _inputCircle(
                            _showStickers ? Icons.keyboard_rounded : Icons.emoji_emotions_rounded,
                            () {
                              FocusScope.of(context).unfocus();
                              setState(() => _showStickers = !_showStickers);
                            },
                            active: _showStickers,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _controller,
                              focusNode: _focusNode,
                              maxLines: 4,
                              minLines: 1,
                              maxLength: _CommentValidators.maxCommentLength,
                              cursorColor: _Ui.text(context),
                              onTap: () {
                                if (_showStickers) setState(() => _showStickers = false);
                              },
                              style: TextStyle(fontSize: 13.5, color: _Ui.text(context)),
                              decoration: InputDecoration(
                                counterText: '',
                                hintText: _replyingTo != null ? 'Votre réponse...' : 'Votre commentaire...',
                                hintStyle: TextStyle(fontSize: 13, color: _Ui.grey(context)),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide.none),
                                filled: true,
                                fillColor: _Ui.soft(context),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () {
                              if (_isSubmitting || !canSubmit) return;
                              if (hasTextOrImage) {
                                _submitComment();
                              } else {
                                _startRecording();
                              }
                            },
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: !canSubmit
                                    ? _Ui.soft(context)
                                    : hasTextOrImage
                                        ? _Ui.text(context)
                                        : _Ui.soft(context),
                                shape: BoxShape.circle,
                              ),
                              child: _isSubmitting
                                  ? Padding(
                                      padding: const EdgeInsets.all(10),
                                      child: CircularProgressIndicator(strokeWidth: 2, color: _Ui.bg(context)),
                                    )
                                  : Icon(
                                      hasTextOrImage ? Icons.send_rounded : Icons.mic_rounded,
                                      color: !canSubmit
                                          ? _Ui.grey(context)
                                          : hasTextOrImage
                                              ? _Ui.bg(context)
                                              : _Ui.text(context),
                                      size: 19,
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Bouton circulaire soft 36 (comme les pilules du strip HUB)
  Widget _inputCircle(IconData icon, VoidCallback onTap, {bool active = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: active ? _Ui.text(context) : _Ui.soft(context),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 17, color: active ? _Ui.bg(context) : _Ui.text(context)),
      ),
    );
  }

  Widget _buildStickerPicker() {
    return Container(
      height: 250,
      decoration: BoxDecoration(
        color: _Ui.bg(context),
        border: Border(top: BorderSide(color: _Ui.line(context))),
      ),
      child: DefaultTabController(
        length: 4,
        child: Column(
          children: [
            TabBar(
              labelColor: _Ui.text(context),
              unselectedLabelColor: _Ui.grey(context),
              indicatorColor: _Ui.text(context),
              indicatorWeight: 2.5,
              labelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
              unselectedLabelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
              tabs: const [
                Tab(text: 'Émojis'),
                Tab(text: 'Réactions'),
                Tab(text: 'Objets'),
                Tab(text: 'Drapeaux'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildStickerGrid(_emojis),
                  _buildStickerGrid(_reactions),
                  _buildStickerGrid(_objects),
                  _buildStickerGrid(_flags),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStickerGrid(List<String> items) {
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 8,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) => InkWell(
        onTap: () => _insertSticker(items[index]),
        borderRadius: BorderRadius.circular(10),
        child: Center(child: Text(items[index], style: const TextStyle(fontSize: 24))),
      ),
    );
  }
}

// ============================================================================
// BULLE DE COMMENTAIRE — charte HUB (stateful : texte repliable, double-tap)
// ============================================================================
class _CommentBubble extends ConsumerStatefulWidget {
  final Comment comment;
  final String? currentUserId;
  final bool isReply;
  final int depth;
  final bool isLastReply;
  final String? reaction; // 🆕
  final VoidCallback onLongPress;
  final VoidCallback onMenuTap;
  final VoidCallback onLike;
  final VoidCallback onReply;
  final VoidCallback onReact;

  const _CommentBubble({
    super.key,
    required this.comment,
    required this.currentUserId,
    required this.isReply,
    required this.depth,
    required this.isLastReply,
    required this.onLongPress,
    required this.onMenuTap,
    required this.onLike,
    required this.onReply,
    required this.onReact,
    this.reaction,
  });

  @override
  ConsumerState<_CommentBubble> createState() => _CommentBubbleState();
}

class _CommentBubbleState extends ConsumerState<_CommentBubble> {
  bool _textExpanded = false;

  // 🆕 Viewer image plein écran avec zoom
  void _openImage(String url) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        fullscreen: true,
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                maxScale: 5,
                child: Center(
                  child: CachedNetworkImage(imageUrl: url, fit: BoxFit.contain),
                ),
              ),
            ),
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              right: 12,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                  ),
                  child: const Icon(Icons.close_rounded, color: Colors.white, size: 20),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final comment = widget.comment;
    final hasAudio = comment.audioUrl != null && comment.audioUrl!.isNotEmpty;
    final hasImage = comment.imageUrl != null && comment.imageUrl!.isNotEmpty;

    final authorProfile = ref.watch(userProfileProvider(comment.userId)).valueOrNull;
    CertificationTier? tier;
    CertificationStatus? status;
    bool isCertified = false;
    bool isLegacyVerified = false;

    if (authorProfile != null) {
      tier = CertificationTierX.parse(authorProfile['certification_tier']);
      status = CertificationStatusX.parse(authorProfile['certification_status']);
      isCertified = status == CertificationStatus.approved || status == CertificationStatus.generated;
      isLegacyVerified = authorProfile['is_verified'] == true;
    }

    // 🆕 Texte long repliable
    final content = comment.content;
    final isLong = content.length > _CommentValidators.collapseThreshold;
    final display = (!isLong || _textExpanded) ? content : '${content.substring(0, _CommentValidators.collapseThreshold)}…';

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.isReply)
            SizedBox(
              width: 40,
              child: Stack(
                children: [
                  Positioned(
                    left: 20,
                    top: 0,
                    bottom: widget.isLastReply ? null : 0,
                    height: widget.isLastReply ? 24 : null,
                    child: Container(
                      width: 2,
                      decoration: BoxDecoration(color: _Ui.line(context), borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    top: 24,
                    child: Container(
                      width: 16,
                      height: 2,
                      decoration: BoxDecoration(color: _Ui.line(context), borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: widget.isReply ? 0 : 12, right: 12, bottom: 4),
              child: GestureDetector(
                onLongPress: widget.onLongPress,
                onDoubleTap: () {
                  if (!comment.isLiked) widget.onLike(); // 🆕 double-tap = like
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: _Ui.bg(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _Ui.line(context)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 📌 Badge épinglé (ligne dédiée, plus de chevauchement)
                      if (comment.isPinned)
                        Padding(
                          padding: const EdgeInsets.only(left: 16, top: 10),
                          child: Row(
                            children: [
                              const Icon(Icons.push_pin_rounded, size: 12, color: _kGold),
                              const SizedBox(width: 4),
                              Text('Épinglé', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _kGold, letterSpacing: 0.4)),
                            ],
                          ),
                        ),
                      ListTile(
                        contentPadding: const EdgeInsets.only(left: 16, right: 8, top: 4),
                        leading: Container(
                          width: widget.isReply ? 30 : 34,
                          height: widget.isReply ? 30 : 34,
                          padding: const EdgeInsets.all(1.5),
                          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _Ui.line(context))),
                          child: ClipOval(
                            child: comment.userAvatar != null && comment.userAvatar!.isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: comment.userAvatar!,
                                    fit: BoxFit.cover,
                                    placeholder: (_, __) => Container(color: _Ui.soft(context)),
                                    errorWidget: (_, __, ___) => Container(color: _Ui.soft(context), child: Icon(Icons.person, size: 14, color: _Ui.grey(context))),
                                  )
                                : Container(color: _Ui.soft(context), child: Icon(Icons.person, size: 14, color: _Ui.grey(context))),
                          ),
                        ),
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                _CommentValidators.sanitize(comment.userName),
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _Ui.text(context)),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isCertified)
                              CertificationNameBadge(
                                tier: tier,
                                status: status,
                                showLabel: false,
                                iconSize: 13,
                                padding: const EdgeInsets.only(left: 4),
                              )
                            else if (isLegacyVerified)
                              const Padding(
                                padding: EdgeInsets.only(left: 4),
                                child: Icon(Icons.verified_rounded, color: _kGold, size: 13),
                              ),
                            const SizedBox(width: 6),
                            Text(
                              timeago.format(comment.createdAt, locale: 'fr'),
                              style: TextStyle(fontSize: 10.5, color: _Ui.grey(context)),
                            ),
                          ],
                        ),
                        trailing: IconButton(
                          icon: Icon(Icons.more_vert_rounded, size: 20, color: _Ui.grey(context)),
                          onPressed: widget.onMenuTap,
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ),
                      if (content.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              RichText(
                                text: TextSpan(
                                  style: TextStyle(fontSize: 13.5, height: 1.4, color: _Ui.text(context)),
                                  children: _buildContentWithMentions(display),
                                ),
                              ),
                              if (isLong)
                                GestureDetector(
                                  onTap: () => setState(() => _textExpanded = !_textExpanded),
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      _textExpanded ? 'Réduire' : 'Voir plus',
                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _Ui.grey(context)),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      if (hasImage)
                        Padding(
                          padding: const EdgeInsets.only(left: 16, right: 16, top: 8),
                          child: GestureDetector(
                            onTap: () => _openImage(comment.imageUrl!),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: CachedNetworkImage(
                                imageUrl: comment.imageUrl!,
                                height: 160,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                placeholder: (_, __) => Container(
                                  height: 160,
                                  color: _Ui.soft(context),
                                  child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: _Ui.text(context))),
                                ),
                                errorWidget: (_, __, ___) => Container(
                                  height: 160,
                                  color: _Ui.soft(context),
                                  child: Icon(Icons.broken_image_outlined, color: _Ui.grey(context)),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (hasAudio)
                        Padding(
                          padding: const EdgeInsets.only(left: 16, right: 16, top: 8, bottom: 4),
                          child: _CommentAudioPlayer(audioUrl: comment.audioUrl!, isLocal: false),
                        ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: Row(
                          children: [
                            _actionButton(
                              icon: comment.isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                              iconColor: comment.isLiked ? _Ui.live : _Ui.grey(context),
                              label: comment.likesCount > 0 ? '${comment.likesCount}' : '',
                              onTap: widget.onLike,
                            ),
                            const SizedBox(width: 8),
                            _actionButton(
                              icon: Icons.add_reaction_rounded,
                              iconColor: _Ui.grey(context),
                              label: '',
                              onTap: widget.onReact,
                            ),
                            // 🆕 Chip réaction locale
                            if (widget.reaction != null) ...[
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: widget.onReact,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: _Ui.soft(context),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: _Ui.line(context)),
                                  ),
                                  child: Text(widget.reaction!, style: const TextStyle(fontSize: 13)),
                                ),
                              ),
                            ],
                            const SizedBox(width: 8),
                            _actionButton(
                              icon: Icons.reply_rounded,
                              iconColor: _Ui.grey(context),
                              label: 'Répondre',
                              onTap: widget.onReply,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<TextSpan> _buildContentWithMentions(String content) {
    final spans = <TextSpan>[];
    final regex = RegExp(r'(@\w+)');
    final matches = regex.allMatches(content);

    int lastEnd = 0;
    for (final match in matches) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: content.substring(lastEnd, match.start)));
      }
      spans.add(TextSpan(
        text: match.group(0),
        style: const TextStyle(fontWeight: FontWeight.w800, decoration: TextDecoration.underline),
      ));
      lastEnd = match.end;
    }
    if (lastEnd < content.length) {
      spans.add(TextSpan(text: content.substring(lastEnd)));
    }
    return spans;
  }

  Widget _actionButton({required IconData icon, required Color iconColor, required String label, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: iconColor),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 4),
              Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: iconColor)),
            ],
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// LECTEUR AUDIO — charte HUB (cercle noir, waveform neutre, subscriptions nettoyées)
// ============================================================================
class _CommentAudioPlayer extends StatefulWidget {
  final String audioUrl;
  final bool isLocal;

  const _CommentAudioPlayer({required this.audioUrl, this.isLocal = false});

  @override
  State<_CommentAudioPlayer> createState() => _CommentAudioPlayerState();
}

class _CommentAudioPlayerState extends State<_CommentAudioPlayer> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  StreamSubscription? _s1, _s2, _s3;

  final List<double> _wavePattern = [0.4, 0.7, 0.5, 0.9, 0.6, 0.4, 0.8, 1.0, 0.5, 0.3, 0.7, 0.8, 0.4, 0.6];

  @override
  void initState() {
    super.initState();
    if (widget.isLocal && !kIsWeb) {
      _audioPlayer.setSourceDeviceFile(widget.audioUrl);
    } else {
      _audioPlayer.setSourceUrl(widget.audioUrl);
    }

    _s1 = _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _isPlaying = state == PlayerState.playing);
    });
    _s2 = _audioPlayer.onDurationChanged.listen((d) {
      if (mounted) setState(() => _duration = d);
    });
    _s3 = _audioPlayer.onPositionChanged.listen((p) {
      if (mounted) setState(() => _position = p);
    });
  }

  @override
  void dispose() {
    _s1?.cancel();
    _s2?.cancel();
    _s3?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return "$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    final progress = _duration.inMilliseconds > 0 ? _position.inMilliseconds / _duration.inMilliseconds : 0.0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _Ui.soft(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _Ui.line(context)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              if (_isPlaying) {
                _audioPlayer.pause();
              } else {
                _audioPlayer.resume();
              }
              HapticFeedback.selectionClick();
            },
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(color: _Ui.text(context), shape: BoxShape.circle),
              child: Icon(_isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, color: _Ui.bg(context), size: 20),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                const barWidth = 3.0;
                const spacing = 2.0;
                final barCount = (constraints.maxWidth / (barWidth + spacing)).floor();

                return GestureDetector(
                  onTapDown: (details) {
                    if (_duration.inMilliseconds > 0) {
                      _audioPlayer.seek(Duration(
                        milliseconds: (_duration.inMilliseconds * (details.localPosition.dx / constraints.maxWidth).clamp(0.0, 1.0)).round(),
                      ));
                    }
                  },
                  child: Container(
                    height: 24,
                    color: Colors.transparent,
                    child: Row(
                      children: List.generate(barCount, (index) {
                        final isPlayed = (index / barCount) <= progress;
                        return Container(
                          width: barWidth,
                          height: 24 * _wavePattern[index % _wavePattern.length],
                          margin: const EdgeInsets.only(right: spacing),
                          decoration: BoxDecoration(
                            color: isPlayed ? _Ui.text(context) : _Ui.line(context),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        );
                      }),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 10),
          Text(
            _formatDuration(_duration.inSeconds > 0 && !_isPlaying && _position.inSeconds == 0 ? _duration : _position),
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: _Ui.grey(context)),
          ),
        ],
      ),
    );
  }
}
