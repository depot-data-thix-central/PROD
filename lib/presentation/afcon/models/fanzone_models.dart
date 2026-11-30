// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/models/fanzone_models.dart
// 🎉 MODÈLES FAN ZONE CAN 2027 — ZÉRO MOCK
// ─ Feed USER : posts + likes + commentaires
// ─ ADMIN-ONLY : sondages · pronostics · événements · challenges · zones pays
//   (zones pays créées APRÈS qualification, par l'admin)
// ─ JSON snake_case · colonnes plates author_* (pas de jointure N+1)
// ─ 100 % défensif · pur Dart (aucun import material)
// ═══════════════════════════════════════════════════════════════════════════

// ═══════════════════════════════════════════════════════════════════════════
// 👤 AUTEUR / MEMBRE
// ═══════════════════════════════════════════════════════════════════════════

class FanUser {
  const FanUser({
    required this.id,
    required this.name,
    this.avatarUrl,
    this.verified = false,
    this.countryIso,
    this.points = 0,
    this.role = 'user',
  });

  final String id;
  final String name;
  final String? avatarUrl;
  final bool verified;
  final String? countryIso;
  final int points;
  final String role; // user | agent | supervisor | admin

  bool get isAdmin => role == 'admin' || role == 'supervisor';

  String get initial {
    final t = name.trim();
    return t.isEmpty ? '?' : t.substring(0, 1).toUpperCase();
  }

  factory FanUser.fromJson(Map<String, dynamic> j) => FanUser(
        id: '${j['id'] ?? j['user_id'] ?? j['author_id'] ?? ''}',
        name:
            '${j['name'] ?? j['user_name'] ?? j['author_name'] ?? 'Supporter'}',
        avatarUrl: _str(j['avatar_url'] ?? j['author_avatar_url']),
        verified: _bool(j['verified'] ?? j['author_verified']),
        countryIso: _str(j['country_iso'] ?? j['author_country_iso']),
        points: _int(j['points']),
        role: '${j['role'] ?? 'user'}',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'avatar_url': avatarUrl,
        'verified': verified,
        'country_iso': countryIso,
        'points': points,
        'role': role,
      };
}

// ═══════════════════════════════════════════════════════════════════════════
// 📰 POST COMMUNAUTAIRE (feed — créé par l'USER)
// ═══════════════════════════════════════════════════════════════════════════

enum FanMediaType { none, image, video }

FanMediaType _mediaType(String? raw) {
  final v = (raw ?? '').toLowerCase().trim();
  if (v == 'video') return FanMediaType.video;
  if (v == 'image' || v == 'photo' || v == 'picture') return FanMediaType.image;
  return FanMediaType.none;
}

class FanPost {
  const FanPost({
    required this.id,
    required this.authorId,
    required this.author,
    required this.createdAt,
    required this.text,
    this.hashtags = const [],
    this.mediaUrl,
    this.mediaType = FanMediaType.none,
    this.durationSec,
    this.likes = 0,
    this.comments = 0,
    this.shares = 0,
    this.likedByMe = false,
    this.isOfficial = false,
    this.matchId,
    this.zoneIso, // zone pays rattachée (optionnel)
  });

  final String id;
  final String authorId;
  final FanUser author;
  final DateTime createdAt;
  final String text;
  final List<String> hashtags;
  final String? mediaUrl;
  final FanMediaType mediaType;
  final int? durationSec;
  final int likes;
  final int comments;
  final int shares;
  final bool likedByMe;
  final bool isOfficial; // publié par l'admin/dashboard
  final String? matchId;
  final String? zoneIso;

  FanPost copyWith({
    String? text,
    List<String>? hashtags,
    String? mediaUrl,
    FanMediaType? mediaType,
    int? durationSec,
    int? likes,
    int? comments,
    int? shares,
    bool? likedByMe,
    bool? isOfficial,
    String? matchId,
    String? zoneIso,
    FanUser? author,
    DateTime? createdAt,
  }) =>
      FanPost(
        id: id,
        authorId: authorId,
        author: author ?? this.author,
        createdAt: createdAt ?? this.createdAt,
        text: text ?? this.text,
        hashtags: hashtags ?? this.hashtags,
        mediaUrl: mediaUrl ?? this.mediaUrl,
        mediaType: mediaType ?? this.mediaType,
        durationSec: durationSec ?? this.durationSec,
        likes: likes ?? this.likes,
        comments: comments ?? this.comments,
        shares: shares ?? this.shares,
        likedByMe: likedByMe ?? this.likedByMe,
        isOfficial: isOfficial ?? this.isOfficial,
        matchId: matchId ?? this.matchId,
        zoneIso: zoneIso ?? this.zoneIso,
      );

  static FanPost? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final m = Map<String, dynamic>.from(json);
    final id = m['id'];
    if (id == null) return null;
    final authorRaw =
        m['author'] is Map ? Map<String, dynamic>.from(m['author'] as Map) : m;
    final author = FanUser.fromJson({
      'id': m['author_id'] ?? authorRaw['id'] ?? authorRaw['user_id'],
      'name': m['author_name'] ?? authorRaw['name'] ?? authorRaw['user_name'],
      'avatar_url': m['author_avatar_url'] ?? authorRaw['avatar_url'],
      'verified': m['author_verified'] ?? authorRaw['verified'],
      'country_iso': m['author_country_iso'] ?? authorRaw['country_iso'],
    });
    return FanPost(
      id: '$id',
      authorId: '${m['author_id'] ?? author.id}',
      author: author,
      createdAt:
          DateTime.tryParse('${m['created_at'] ?? ''}') ?? DateTime.now(),
      text: '${m['text'] ?? m['content'] ?? ''}',
      hashtags: _strList(m['hashtags']),
      mediaUrl: _str(m['media_url']),
      mediaType: _mediaType(m['media_type'] as String?),
      durationSec: _intOrNull(m['duration_sec']),
      likes: _int(m['likes_count'] ?? m['likes']),
      comments: _int(m['comments_count'] ?? m['comments']),
      shares: _int(m['shares_count'] ?? m['shares']),
      likedByMe: _bool(m['liked_by_me']),
      isOfficial: _bool(m['is_official']),
      matchId: _str(m['match_id']),
      zoneIso: _str(m['zone_iso']),
    );
  }

  Map<String, dynamic> toInsertJson() => {
        'text': text,
        'hashtags': hashtags,
        'media_url': mediaUrl,
        'media_type': mediaType.name,
        'duration_sec': durationSec,
        'is_official': isOfficial,
        'match_id': matchId,
        'zone_iso': zoneIso,
      };
}

// ═══════════════════════════════════════════════════════════════════════════
// 📝 BROUILLON DE POST (création user)
// ═══════════════════════════════════════════════════════════════════════════

class FanPostDraft {
  const FanPostDraft({
    required this.text,
    this.hashtags = const [],
    this.mediaUrl,
    this.mediaType = FanMediaType.none,
    this.durationSec,
    this.matchId,
    this.zoneIso,
  });

  final String text;
  final List<String> hashtags;
  final String? mediaUrl;
  final FanMediaType mediaType;
  final int? durationSec;
  final String? matchId;
  final String? zoneIso;

  bool get isValid {
    final t = text.trim();
    return t.isNotEmpty && t.length <= 1000;
  }

  static List<String> extractHashtags(String text) {
    final out = <String>[];
    final re = RegExp(r'#([\p{L}\p{N}_]{2,30})', unicode: true);
    for (final m in re.allMatches(text)) {
      final tag = m.group(1);
      if (tag != null &&
          !out.any((e) => e.toLowerCase() == tag.toLowerCase())) {
        out.add(tag);
      }
    }
    return out;
  }

  FanPost toPost(
          {required String id, required FanUser author, required DateTime now}) =>
      FanPost(
        id: id,
        authorId: author.id,
        author: author,
        createdAt: now,
        text: text.trim(),
        hashtags: hashtags.isEmpty ? extractHashtags(text) : hashtags,
        mediaUrl: mediaUrl,
        mediaType: mediaType,
        durationSec: durationSec,
        matchId: matchId,
        zoneIso: zoneIso,
      );
}

// ═══════════════════════════════════════════════════════════════════════════
// 💬 COMMENTAIRE (user)
// ═══════════════════════════════════════════════════════════════════════════

class FanComment {
  const FanComment({
    required this.id,
    required this.postId,
    required this.authorId,
    required this.author,
    required this.text,
    required this.createdAt,
    this.parentId,
    this.likes = 0,
    this.likedByMe = false,
  });

  final String id;
  final String postId;
  final String authorId;
  final FanUser author;
  final String text;
  final DateTime createdAt;
  final String? parentId;
  final int likes;
  final bool likedByMe;

  FanComment copyWith({int? likes, bool? likedByMe}) => FanComment(
        id: id,
        postId: postId,
        authorId: authorId,
        author: author,
        text: text,
        createdAt: createdAt,
        parentId: parentId,
        likes: likes ?? this.likes,
        likedByMe: likedByMe ?? this.likedByMe,
      );

  static FanComment? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final m = Map<String, dynamic>.from(json);
    final id = m['id'];
    final postId = m['post_id'];
    if (id == null || postId == null) return null;
    final authorRaw =
        m['author'] is Map ? Map<String, dynamic>.from(m['author'] as Map) : m;
    return FanComment(
      id: '$id',
      postId: '$postId',
      authorId: '${m['author_id'] ?? authorRaw['id'] ?? ''}',
      author: FanUser.fromJson({
        'id': m['author_id'] ?? authorRaw['id'],
        'name': m['author_name'] ?? authorRaw['name'],
        'avatar_url': m['author_avatar_url'] ?? authorRaw['avatar_url'],
        'verified': m['author_verified'] ?? authorRaw['verified'],
      }),
      text: '${m['text'] ?? m['content'] ?? ''}',
      createdAt:
          DateTime.tryParse('${m['created_at'] ?? ''}') ?? DateTime.now(),
      parentId: _str(m['parent_id']),
      likes: _int(m['likes_count'] ?? m['likes']),
      likedByMe: _bool(m['liked_by_me']),
    );
  }

  Map<String, dynamic> toInsertJson() => {
        'post_id': postId,
        'text': text.trim(),
        if (parentId != null) 'parent_id': parentId,
      };
}

// ═══════════════════════════════════════════════════════════════════════════
// 🗳️ OPTION DE VOTE (sondage + pronostic — créées par l'ADMIN)
// ═══════════════════════════════════════════════════════════════════════════

class FanVoteOption {
  const FanVoteOption({
    required this.id,
    required this.label,
    this.votes = 0,
    this.flag,
    this.meta,
  });

  final String id;
  final String label;
  final int votes;
  final String? flag;
  final Map<String, dynamic>? meta;

  double percentOf(int total) =>
      total <= 0 ? 0 : (votes / total * 100).clamp(0, 100);

  FanVoteOption copyWith({int? votes}) => FanVoteOption(
        id: id,
        label: label,
        votes: votes ?? this.votes,
        flag: flag,
        meta: meta,
      );

  static FanVoteOption? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final m = Map<String, dynamic>.from(json);
    final id = m['id'];
    if (id == null) return null;
    return FanVoteOption(
      id: '$id',
      label: '${m['label'] ?? m['text'] ?? ''}',
      votes: _int(m['votes'] ?? m['votes_count']),
      flag: _str(m['flag']),
      meta: m['meta'] is Map ? Map<String, dynamic>.from(m['meta'] as Map) : null,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📊 SONDAGE (ADMIN) — user vote
// ═══════════════════════════════════════════════════════════════════════════

class FanPoll {
  const FanPoll({
    required this.id,
    required this.question,
    required this.options,
    this.endsAt,
    this.votedOptionId,
    this.totalVotes,
    this.zoneIso,
  });

  final String id;
  final String question;
  final List<FanVoteOption> options;
  final DateTime? endsAt;
  final String? votedOptionId;
  final int? totalVotes;
  final String? zoneIso;

  int get computedTotal => totalVotes ?? options.fold(0, (s, o) => s + o.votes);
  bool get isOpen => endsAt == null || endsAt!.isAfter(DateTime.now());
  bool get hasVoted => votedOptionId != null;

  FanPoll copyWith(
          {List<FanVoteOption>? options,
          String? votedOptionId,
          int? totalVotes}) =>
      FanPoll(
        id: id,
        question: question,
        options: options ?? this.options,
        endsAt: endsAt,
        votedOptionId: votedOptionId ?? this.votedOptionId,
        totalVotes: totalVotes ?? this.totalVotes,
        zoneIso: zoneIso,
      );

  static FanPoll? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final m = Map<String, dynamic>.from(json);
    final id = m['id'];
    if (id == null) return null;
    final options = _optionsFrom(m['options']);
    if (options.isEmpty) return null;
    return FanPoll(
      id: '$id',
      question: '${m['question'] ?? m['title'] ?? ''}',
      options: options,
      endsAt: DateTime.tryParse('${m['ends_at'] ?? ''}'),
      votedOptionId: _str(m['voted_option_id']),
      totalVotes: _intOrNull(m['total_votes']),
      zoneIso: _str(m['zone_iso']),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎯 PRONOSTIC (ADMIN) — user vote (options = scores)
// ═══════════════════════════════════════════════════════════════════════════

class FanPrediction {
  const FanPrediction({
    required this.id,
    required this.title,
    required this.homeLabel,
    required this.homeFlag,
    required this.awayLabel,
    required this.awayFlag,
    required this.options,
    this.matchId,
    this.endsAt,
    this.votedOptionId,
    this.totalVotes,
    this.zoneIso,
  });

  final String id;
  final String title;
  final String homeLabel;
  final String homeFlag;
  final String awayLabel;
  final String awayFlag;
  final List<FanVoteOption> options;
  final String? matchId;
  final DateTime? endsAt;
  final String? votedOptionId;
  final int? totalVotes;
  final String? zoneIso;

  int get computedTotal => totalVotes ?? options.fold(0, (s, o) => s + o.votes);
  bool get isOpen => endsAt == null || endsAt!.isAfter(DateTime.now());
  bool get hasVoted => votedOptionId != null;

  FanPrediction copyWith(
          {List<FanVoteOption>? options,
          String? votedOptionId,
          int? totalVotes}) =>
      FanPrediction(
        id: id,
        title: title,
        homeLabel: homeLabel,
        homeFlag: homeFlag,
        awayLabel: awayLabel,
        awayFlag: awayFlag,
        options: options ?? this.options,
        matchId: matchId,
        endsAt: endsAt,
        votedOptionId: votedOptionId ?? this.votedOptionId,
        totalVotes: totalVotes ?? this.totalVotes,
        zoneIso: zoneIso,
      );

  static FanPrediction? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final m = Map<String, dynamic>.from(json);
    final id = m['id'];
    if (id == null) return null;
    final options = _optionsFrom(m['options']);
    if (options.isEmpty) return null;
    return FanPrediction(
      id: '$id',
      title: '${m['title'] ?? ''}',
      homeLabel: '${m['home_label'] ?? ''}',
      homeFlag: '${m['home_flag'] ?? '🏳️'}',
      awayLabel: '${m['away_label'] ?? ''}',
      awayFlag: '${m['away_flag'] ?? '🏳️'}',
      options: options,
      matchId: _str(m['match_id']),
      endsAt: DateTime.tryParse('${m['ends_at'] ?? ''}'),
      votedOptionId: _str(m['voted_option_id']),
      totalVotes: _intOrNull(m['total_votes']),
      zoneIso: _str(m['zone_iso']),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📅 ÉVÉNEMENT (ADMIN) — user s'inscrit
// ═══════════════════════════════════════════════════════════════════════════

class FanEvent {
  const FanEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.startsAt,
    this.endsAt,
    this.coverUrl,
    this.capacity,
    this.registeredCount = 0,
    this.registeredByMe = false,
    this.tag,
    this.zoneIso,
  });

  final String id;
  final String title;
  final String description;
  final String location;
  final DateTime startsAt;
  final DateTime? endsAt;
  final String? coverUrl;
  final int? capacity;
  final int registeredCount;
  final bool registeredByMe;
  final String? tag;
  final String? zoneIso;

  bool get isFull => capacity != null && registeredCount >= capacity!;
  double get fillRatio => capacity == null || capacity == 0
      ? 0
      : (registeredCount / capacity!).clamp(0, 1);

  FanEvent copyWith({int? registeredCount, bool? registeredByMe}) => FanEvent(
        id: id,
        title: title,
        description: description,
        location: location,
        startsAt: startsAt,
        endsAt: endsAt,
        coverUrl: coverUrl,
        capacity: capacity,
        registeredCount: registeredCount ?? this.registeredCount,
        registeredByMe: registeredByMe ?? this.registeredByMe,
        tag: tag,
        zoneIso: zoneIso,
      );

  static FanEvent? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final m = Map<String, dynamic>.from(json);
    final id = m['id'];
    final start = DateTime.tryParse('${m['starts_at'] ?? ''}');
    if (id == null || start == null) return null;
    return FanEvent(
      id: '$id',
      title: '${m['title'] ?? ''}',
      description: '${m['description'] ?? ''}',
      location: '${m['location'] ?? m['venue'] ?? ''}',
      startsAt: start,
      endsAt: DateTime.tryParse('${m['ends_at'] ?? ''}'),
      coverUrl: _str(m['cover_url']),
      capacity: _intOrNull(m['capacity']),
      registeredCount: _int(m['registered_count']),
      registeredByMe: _bool(m['registered_by_me']),
      tag: _str(m['tag']),
      zoneIso: _str(m['zone_iso']),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏆 CHALLENGE (ADMIN) — user participe (photo / commentaire)
// ═══════════════════════════════════════════════════════════════════════════

enum FanChallengeStatus { active, closed, draft }

FanChallengeStatus _challengeStatus(String? raw) {
  final v = (raw ?? '').toLowerCase().trim();
  if (v == 'closed' || v == 'termine' || v == 'terminé') {
    return FanChallengeStatus.closed;
  }
  if (v == 'draft' || v == 'brouillon') return FanChallengeStatus.draft;
  return FanChallengeStatus.active;
}

class FanChallenge {
  const FanChallenge({
    required this.id,
    required this.title,
    required this.description,
    required this.rules,
    this.imageUrl,
    this.prize,
    this.startsAt,
    this.endsAt,
    this.participationCount = 0,
    this.participatedByMe = false,
    this.status = FanChallengeStatus.active,
    this.zoneIso,
  });

  final String id;
  final String title;
  final String description;
  final List<String> rules;
  final String? imageUrl;
  final String? prize;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final int participationCount;
  final bool participatedByMe;
  final FanChallengeStatus status;
  final String? zoneIso;

  bool get isOpen =>
      status == FanChallengeStatus.active &&
      (endsAt == null || endsAt!.isAfter(DateTime.now()));

  FanChallenge copyWith(
          {int? participationCount, bool? participatedByMe}) =>
      FanChallenge(
        id: id,
        title: title,
        description: description,
        rules: rules,
        imageUrl: imageUrl,
        prize: prize,
        startsAt: startsAt,
        endsAt: endsAt,
        participationCount: participationCount ?? this.participationCount,
        participatedByMe: participatedByMe ?? this.participatedByMe,
        status: status,
        zoneIso: zoneIso,
      );

  static FanChallenge? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final m = Map<String, dynamic>.from(json);
    final id = m['id'];
    if (id == null) return null;
    return FanChallenge(
      id: '$id',
      title: '${m['title'] ?? ''}',
      description: '${m['description'] ?? ''}',
      rules: _strList(m['rules']),
      imageUrl: _str(m['image_url']),
      prize: _str(m['prize']),
      startsAt: DateTime.tryParse('${m['starts_at'] ?? ''}'),
      endsAt: DateTime.tryParse('${m['ends_at'] ?? ''}'),
      participationCount: _int(m['participation_count']),
      participatedByMe: _bool(m['participated_by_me']),
      status: _challengeStatus(m['status'] as String?),
      zoneIso: _str(m['zone_iso']),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌍 ZONE PAYS (ADMIN — créée APRÈS qualification)
// ═══════════════════════════════════════════════════════════════════════════

class FanZoneCountry {
  const FanZoneCountry({
    required this.iso,
    required this.name,
    required this.flag,
    required this.qualified,
    this.accentHex,
    this.postCount = 0,
    this.memberCount = 0,
    this.teamId,
    this.createdAt,
  });

  final String iso; // ISO2 (ke, tz, ug, sn, ma, …)
  final String name;
  final String flag; // emoji drapeau
  final bool qualified; // true = zone ouverte (qualification validée par admin)
  final String? accentHex; // "#RRGGBB" pour l'UI (parse côté page)
  final int postCount;
  final int memberCount;
  final String? teamId; // lien table teams CAN
  final DateTime? createdAt;

  static FanZoneCountry? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final m = Map<String, dynamic>.from(json);
    final iso = m['iso'] ?? m['iso2'];
    if (iso == null) return null;
    return FanZoneCountry(
      iso: '$iso'.toLowerCase(),
      name: '${m['name'] ?? ''}',
      flag: '${m['flag'] ?? '🏳️'}',
      qualified: _bool(m['qualified']),
      accentHex: _str(m['accent_hex']),
      postCount: _int(m['post_count']),
      memberCount: _int(m['member_count']),
      teamId: _str(m['team_id']),
      createdAt: DateTime.tryParse('${m['created_at'] ?? ''}'),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏅 CLASSEMENT · 📖 STORIES (admin / agrégats)
// ═══════════════════════════════════════════════════════════════════════════

class FanLeaderboardEntry {
  const FanLeaderboardEntry({required this.rank, required this.user});
  final int rank;
  final FanUser user;

  static FanLeaderboardEntry? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final m = Map<String, dynamic>.from(json);
    if (m['id'] == null && m['user_id'] == null) return null;
    return FanLeaderboardEntry(rank: _int(m['rank']), user: FanUser.fromJson(m));
  }
}

class FanStory {
  const FanStory({
    required this.id,
    required this.userName,
    required this.thumbUrl,
    this.seen = false,
    this.zoneIso,
  });
  final String id;
  final String userName;
  final String thumbUrl;
  final bool seen;
  final String? zoneIso;

  static FanStory? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final m = Map<String, dynamic>.from(json);
    if (m['id'] == null) return null;
    return FanStory(
      id: '${m['id']}',
      userName: '${m['user_name'] ?? m['author_name'] ?? ''}',
      thumbUrl: '${m['thumb_url'] ?? m['media_url'] ?? ''}',
      seen: _bool(m['seen']),
      zoneIso: _str(m['zone_iso']),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧠 ÉTAT GLOBAL FAN ZONE (initial = VIDE, aucun mock)
// ═══════════════════════════════════════════════════════════════════════════

class FanZoneState {
  const FanZoneState({
    this.posts = const [],
    this.polls = const [],
    this.predictions = const [],
    this.events = const [],
    this.challenges = const [],
    this.fanZones = const [],
    this.leaderboard = const [],
    this.stories = const [],
    this.commentsByPost = const {},
    this.myUserId,
    this.myRole = 'user',
    this.isLoading = false,
    this.isPosting = false,
    this.errorMessage,
    this.lastUpdated,
  });

  final List<FanPost> posts;
  final List<FanPoll> polls;
  final List<FanPrediction> predictions;
  final List<FanEvent> events;
  final List<FanChallenge> challenges;
  final List<FanZoneCountry> fanZones; // créé admin après qualification
  final List<FanLeaderboardEntry> leaderboard;
  final List<FanStory> stories;
  final Map<String, List<FanComment>> commentsByPost;
  final String? myUserId;
  final String myRole;
  final bool isLoading;
  final bool isPosting;
  final String? errorMessage;
  final DateTime? lastUpdated;

  bool get isAdmin => myRole == 'admin' || myRole == 'supervisor';

  FanPoll? get featuredPoll => polls.where((p) => p.isOpen).firstOrNull;

  List<FanPrediction> get openPredictions =>
      predictions.where((p) => p.isOpen).toList()
        ..sort((a, b) => (a.endsAt ?? DateTime(2100))
            .compareTo(b.endsAt ?? DateTime(2100)));

  List<FanEvent> get upcomingEvents =>
      events.where((e) => e.startsAt.isAfter(DateTime.now())).toList()
        ..sort((a, b) => a.startsAt.compareTo(b.startsAt));

  List<FanChallenge> get openChallenges =>
      challenges.where((c) => c.isOpen).toList();

  /// Zones pays réellement ouvertes (qualification validée par l'admin).
  List<FanZoneCountry> get qualifiedZones =>
      fanZones.where((z) => z.qualified).toList()
        ..sort((a, b) => b.memberCount.compareTo(a.memberCount));

  bool isMyPost(FanPost p) => myUserId != null && p.authorId == myUserId;
  List<FanComment> commentsFor(String postId) =>
      commentsByPost[postId] ?? const [];

  FanZoneState copyWith({
    List<FanPost>? posts,
    List<FanPoll>? polls,
    List<FanPrediction>? predictions,
    List<FanEvent>? events,
    List<FanChallenge>? challenges,
    List<FanZoneCountry>? fanZones,
    List<FanLeaderboardEntry>? leaderboard,
    List<FanStory>? stories,
    Map<String, List<FanComment>>? commentsByPost,
    String? myUserId,
    String? myRole,
    bool? isLoading,
    bool? isPosting,
    String? errorMessage,
    bool clearError = false,
    DateTime? lastUpdated,
  }) =>
      FanZoneState(
        posts: posts ?? this.posts,
        polls: polls ?? this.polls,
        predictions: predictions ?? this.predictions,
        events: events ?? this.events,
        challenges: challenges ?? this.challenges,
        fanZones: fanZones ?? this.fanZones,
        leaderboard: leaderboard ?? this.leaderboard,
        stories: stories ?? this.stories,
        commentsByPost: commentsByPost ?? this.commentsByPost,
        myUserId: myUserId ?? this.myUserId,
        myRole: myRole ?? this.myRole,
        isLoading: isLoading ?? this.isLoading,
        isPosting: isPosting ?? this.isPosting,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
        lastUpdated: lastUpdated ?? this.lastUpdated,
      );
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧰 HELPERS DE PARSE DÉFENSIFS
// ═══════════════════════════════════════════════════════════════════════════

String? _str(Object? v) => v is String && v.isNotEmpty ? v : null;
bool _bool(Object? v) =>
    v is bool ? v : (v == 1 || v == '1' || v == 'true');
int _int(Object? v) =>
    v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;
int? _intOrNull(Object? v) =>
    v is num ? v.toInt() : int.tryParse('${v ?? ''}');

List<String> _strList(Object? v) {
  if (v is List) return v.map((e) => '$e').where((e) => e.isNotEmpty).toList();
  if (v is String) {
    return v
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }
  return const [];
}

List<FanVoteOption> _optionsFrom(Object? raw) {
  if (raw is! List) return const [];
  return raw
      .map(FanVoteOption.tryFromJson)
      .whereType<FanVoteOption>()
      .toList();
}
