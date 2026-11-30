// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/models/fanzone_models.dart
// 🎉 MODÈLES FAN ZONE CAN 2027
// ─ Contenu créé UNIQUEMENT par le dashboard admin (posts modérés inclus)
// ─ Users : voter (sondage / pronostic), s'inscrire (événement), liker
// ─ JSON snake_case aligné sur les tables Supabase (SQL paire suivante)
// ─ Défensif : tryFromJson partout, aucun crash sur donnée partielle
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
  });

  final String id;
  final String name;
  final String? avatarUrl;
  final bool verified;
  final String? countryIso;
  final int points;

  factory FanUser.fromJson(Map<String, dynamic> j) => FanUser(
        id: '${j['id'] ?? j['user_id'] ?? ''}',
        name: '${j['name'] ?? j['user_name'] ?? 'Supporter'}',
        avatarUrl: j['avatar_url'] is String ? j['avatar_url'] as String : null,
        verified: j['verified'] is bool ? j['verified'] as bool : false,
        countryIso:
            j['country_iso'] is String ? j['country_iso'] as String : null,
        points: (j['points'] as num?)?.toInt() ?? 0,
      );
}

// ═══════════════════════════════════════════════════════════════════════════
// 📰 POST COMMUNAUTAIRE (feed)
// ═══════════════════════════════════════════════════════════════════════════

enum FanMediaType { none, image, video }

class FanPost {
  const FanPost({
    required this.id,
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
  });

  final String id;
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

  FanPost copyWith({int? likes, bool? likedByMe}) => FanPost(
        id: id,
        author: author,
        createdAt: createdAt,
        text: text,
        hashtags: hashtags,
        mediaUrl: mediaUrl,
        mediaType: mediaType,
        durationSec: durationSec,
        likes: likes ?? this.likes,
        comments: comments,
        shares: shares,
        likedByMe: likedByMe ?? this.likedByMe,
      );

  static FanPost? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    if (id == null) return null;
    final media = '${json['media_type'] ?? ''}';
    return FanPost(
      id: '$id',
      author: FanUser.fromJson({
        'id': json['author_id'],
        'name': json['author_name'],
        'avatar_url': json['author_avatar_url'],
        'verified': json['author_verified'],
        'country_iso': json['author_country_iso'],
      }),
      createdAt:
          DateTime.tryParse('${json['created_at'] ?? ''}') ?? DateTime.now(),
      text: '${json['text'] ?? ''}',
      hashtags: (json['hashtags'] as List?)?.map((e) => '$e').toList() ?? const [],
      mediaUrl: json['media_url'] is String ? json['media_url'] as String : null,
      mediaType: media == 'video'
          ? FanMediaType.video
          : media == 'image'
              ? FanMediaType.image
              : FanMediaType.none,
      durationSec: (json['duration_sec'] as num?)?.toInt(),
      likes: (json['likes'] as num?)?.toInt() ?? 0,
      comments: (json['comments'] as num?)?.toInt() ?? 0,
      shares: (json['shares'] as num?)?.toInt() ?? 0,
      likedByMe: json['liked_by_me'] is bool ? json['liked_by_me'] as bool : false,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🗳️ OPTION DE VOTE (sondage + pronostic)
// ═══════════════════════════════════════════════════════════════════════════

class FanVoteOption {
  const FanVoteOption({
    required this.id,
    required this.label,
    this.votes = 0,
    this.flag,
  });

  final String id;
  final String label;
  final int votes;
  final String? flag; // drapeau optionnel (pronostics par pays)

  double percentOf(int total) =>
      total <= 0 ? 0 : (votes / total * 100).clamp(0, 100);

  static FanVoteOption? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    if (id == null) return null;
    return FanVoteOption(
      id: '$id',
      label: '${json['label'] ?? ''}',
      votes: (json['votes'] as num?)?.toInt() ?? 0,
      flag: json['flag'] is String ? json['flag'] as String : null,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📊 SONDAGE (créé par l'admin)
// ═══════════════════════════════════════════════════════════════════════════

class FanPoll {
  const FanPoll({
    required this.id,
    required this.question,
    required this.options,
    this.endsAt,
    this.votedOptionId,
  });

  final String id;
  final String question;
  final List<FanVoteOption> options;
  final DateTime? endsAt;
  final String? votedOptionId;

  int get totalVotes => options.fold(0, (s, o) => s + o.votes);
  bool get isOpen =>
      endsAt == null || endsAt!.isAfter(DateTime.now());
  bool get hasVoted => votedOptionId != null;

  FanPoll copyWith({List<FanVoteOption>? options, String? votedOptionId}) =>
      FanPoll(
        id: id,
        question: question,
        options: options ?? this.options,
        endsAt: endsAt,
        votedOptionId: votedOptionId ?? this.votedOptionId,
      );

  static FanPoll? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    if (id == null) return null;
    final options = (json['options'] as List?)
            ?.map(FanVoteOption.tryFromJson)
            .whereType<FanVoteOption>()
            .toList() ??
        const [];
    if (options.isEmpty) return null;
    return FanPoll(
      id: '$id',
      question: '${json['question'] ?? ''}',
      options: options,
      endsAt: DateTime.tryParse('${json['ends_at'] ?? ''}'),
      votedOptionId:
          json['voted_option_id'] is String ? json['voted_option_id'] as String : null,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎯 PRONOSTIC (créé par l'admin — options = scores)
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
  });

  final String id;
  final String title;
  final String homeLabel;
  final String homeFlag;
  final String awayLabel;
  final String awayFlag;
  final List<FanVoteOption> options; // labels = scores ("2-1")
  final String? matchId;
  final DateTime? endsAt;
  final String? votedOptionId;

  int get totalVotes => options.fold(0, (s, o) => s + o.votes);
  bool get isOpen => endsAt == null || endsAt!.isAfter(DateTime.now());
  bool get hasVoted => votedOptionId != null;

  FanPrediction copyWith(
          {List<FanVoteOption>? options, String? votedOptionId}) =>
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
      );

  static FanPrediction? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    if (id == null) return null;
    final options = (json['options'] as List?)
            ?.map(FanVoteOption.tryFromJson)
            .whereType<FanVoteOption>()
            .toList() ??
        const [];
    if (options.isEmpty) return null;
    return FanPrediction(
      id: '$id',
      title: '${json['title'] ?? ''}',
      homeLabel: '${json['home_label'] ?? ''}',
      homeFlag: '${json['home_flag'] ?? '🏳️'}',
      awayLabel: '${json['away_label'] ?? ''}',
      awayFlag: '${json['away_flag'] ?? '🏳️'}',
      options: options,
      matchId: json['match_id'] is String ? json['match_id'] as String : null,
      endsAt: DateTime.tryParse('${json['ends_at'] ?? ''}'),
      votedOptionId: json['voted_option_id'] is String
          ? json['voted_option_id'] as String
          : null,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📅 ÉVÉNEMENT (créé par l'admin — inscription user)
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

  bool get isFull => capacity != null && registeredCount >= capacity!;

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
      );

  static FanEvent? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final start = DateTime.tryParse('${json['starts_at'] ?? ''}');
    if (id == null || start == null) return null;
    return FanEvent(
      id: '$id',
      title: '${json['title'] ?? ''}',
      description: '${json['description'] ?? ''}',
      location: '${json['location'] ?? ''}',
      startsAt: start,
      endsAt: DateTime.tryParse('${json['ends_at'] ?? ''}'),
      coverUrl: json['cover_url'] is String ? json['cover_url'] as String : null,
      capacity: (json['capacity'] as num?)?.toInt(),
      registeredCount: (json['registered_count'] as num?)?.toInt() ?? 0,
      registeredByMe: json['registered_by_me'] is bool
          ? json['registered_by_me'] as bool
          : false,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏅 CLASSEMENT FAN ZONE · 📖 STORIES · 🌍 PAYS
// ═══════════════════════════════════════════════════════════════════════════

class FanLeaderboardEntry {
  const FanLeaderboardEntry({
    required this.rank,
    required this.user,
  });
  final int rank;
  final FanUser user;

  static FanLeaderboardEntry? tryFromJson(Object? json) {
    if (json is! Map) return null;
    return FanLeaderboardEntry(
      rank: (json['rank'] as num?)?.toInt() ?? 0,
      user: FanUser.fromJson(json),
    );
  }
}

class FanStory {
  const FanStory({
    required this.id,
    required this.userName,
    required this.thumbUrl,
    this.seen = false,
  });
  final String id;
  final String userName;
  final String thumbUrl;
  final bool seen;

  static FanStory? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    if (id == null) return null;
    return FanStory(
      id: '$id',
      userName: '${json['user_name'] ?? ''}',
      thumbUrl: '${json['thumb_url'] ?? ''}',
      seen: json['seen'] is bool ? json['seen'] as bool : false,
    );
  }
}

class FanCountry {
  const FanCountry({
    required this.iso,
    required this.name,
    required this.flag,
    this.qualified = false,
  });
  final String iso;
  final String name;
  final String flag;
  final bool qualified;

  static FanCountry? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final iso = json['iso'];
    if (iso == null) return null;
    return FanCountry(
      iso: '$iso',
      name: '${json['name'] ?? ''}',
      flag: '${json['flag'] ?? '🏳️'}',
      qualified: json['qualified'] is bool ? json['qualified'] as bool : false,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧠 ÉTAT GLOBAL FAN ZONE
// ═══════════════════════════════════════════════════════════════════════════

class FanZoneState {
  const FanZoneState({
    this.posts = const [],
    this.polls = const [],
    this.predictions = const [],
    this.events = const [],
    this.leaderboard = const [],
    this.stories = const [],
    this.countries = const [],
    this.isLoading = false,
    this.errorMessage,
    this.lastUpdated,
  });

  final List<FanPost> posts;
  final List<FanPoll> polls;
  final List<FanPrediction> predictions;
  final List<FanEvent> events;
  final List<FanLeaderboardEntry> leaderboard;
  final List<FanStory> stories;
  final List<FanCountry> countries;
  final bool isLoading;
  final String? errorMessage;
  final DateTime? lastUpdated;

  /// Sondage « express » mis en avant (sidebar / accueil).
  FanPoll? get featuredPoll => polls.where((p) => p.isOpen).firstOrNull;

  /// Pronostics ouverts, deadline la plus proche d'abord.
  List<FanPrediction> get openPredictions => predictions
      .where((p) => p.isOpen)
      .toList()
    ..sort((a, b) =>
        (a.endsAt ?? DateTime(2100)).compareTo(b.endsAt ?? DateTime(2100)));

  /// Événements à venir, chronologiques.
  List<FanEvent> get upcomingEvents => events
      .where((e) => e.startsAt.isAfter(DateTime.now()))
      .toList()
    ..sort((a, b) => a.startsAt.compareTo(b.startsAt));

  FanZoneState copyWith({
    List<FanPost>? posts,
    List<FanPoll>? polls,
    List<FanPrediction>? predictions,
    List<FanEvent>? events,
    List<FanLeaderboardEntry>? leaderboard,
    List<FanStory>? stories,
    List<FanCountry>? countries,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    DateTime? lastUpdated,
  }) =>
      FanZoneState(
        posts: posts ?? this.posts,
        polls: polls ?? this.polls,
        predictions: predictions ?? this.predictions,
        events: events ?? this.events,
        leaderboard: leaderboard ?? this.leaderboard,
        stories: stories ?? this.stories,
        countries: countries ?? this.countries,
        isLoading: isLoading ?? this.isLoading,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
        lastUpdated: lastUpdated ?? this.lastUpdated,
      );
}
