class VideoModel {
  final String id;
  final String title;
  final String description;
  final String channelId;
  final String channelTitle;
  final String thumbnailUrl;
  final String? channelAvatarUrl;
  final DateTime publishedAt;
  final String viewCount;
  final String likeCount;
  final String commentCount;
  final String duration;
  final String categoryId;
  final List<String> tags;

  const VideoModel({
    required this.id,
    required this.title,
    required this.description,
    required this.channelId,
    required this.channelTitle,
    required this.thumbnailUrl,
    this.channelAvatarUrl,
    required this.publishedAt,
    this.viewCount = '0',
    this.likeCount = '0',
    this.commentCount = '0',
    this.duration = '',
    this.categoryId = '',
    this.tags = const [],
  });

  /// Cek apakah video bertipe YouTube Shorts (durasi <= 60 detik atau tag #shorts)
  bool get isShort {
    if (title.toLowerCase().contains('#short') ||
        description.toLowerCase().contains('#short')) {
      return true;
    }
    if (duration.isNotEmpty) {
      if (duration.startsWith('PT') &&
          !duration.contains('H') &&
          !duration.contains('M')) {
        return true;
      }
      if (duration == 'PT1M' || duration == 'PT1M0S' || duration == 'PT60S') {
        return true;
      }
    }
    return false;
  }

  /// Factory constructor for parsing YouTube Search API response (search.list).
  /// Handles `id` as a Map containing `videoId` or as a direct String.
  factory VideoModel.fromSearchJson(Map<String, dynamic> json) {
    String videoId = '';
    final idField = json['id'];
    if (idField is Map<String, dynamic>) {
      videoId = idField['videoId']?.toString() ?? '';
    } else if (idField is String) {
      videoId = idField;
    } else if (idField != null) {
      videoId = idField.toString();
    }

    final snippet = json['snippet'] as Map<String, dynamic>? ?? {};
    final thumbnails = snippet['thumbnails'] as Map<String, dynamic>? ?? {};

    final thumbnailUrl = thumbnails['maxres']?['url']?.toString() ??
        thumbnails['high']?['url']?.toString() ??
        thumbnails['medium']?['url']?.toString() ??
        thumbnails['default']?['url']?.toString() ??
        '';

    final publishedAtStr = snippet['publishedAt']?.toString();
    final publishedAt = publishedAtStr != null
        ? (DateTime.tryParse(publishedAtStr) ?? DateTime.now())
        : DateTime.now();

    return VideoModel(
      id: videoId,
      title: snippet['title']?.toString() ?? '',
      description: snippet['description']?.toString() ?? '',
      channelId: snippet['channelId']?.toString() ?? '',
      channelTitle: snippet['channelTitle']?.toString() ?? '',
      thumbnailUrl: thumbnailUrl,
      channelAvatarUrl: json['channelAvatarUrl']?.toString(),
      publishedAt: publishedAt,
      viewCount: json['viewCount']?.toString() ?? '0',
      likeCount: json['likeCount']?.toString() ?? '0',
      commentCount: json['commentCount']?.toString() ?? '0',
      duration: json['duration']?.toString() ?? '',
      categoryId: snippet['categoryId']?.toString() ?? '',
      tags: const [],
    );
  }

  /// Factory constructor for parsing YouTube Video API response (videos.list).
  /// Parses details including `statistics` and `contentDetails`.
  factory VideoModel.fromVideoJson(Map<String, dynamic> json) {
    String videoId = '';
    final idField = json['id'];
    if (idField is Map<String, dynamic>) {
      videoId = idField['videoId']?.toString() ?? '';
    } else if (idField is String) {
      videoId = idField;
    } else if (idField != null) {
      videoId = idField.toString();
    }

    final snippet = json['snippet'] as Map<String, dynamic>? ?? {};
    final contentDetails = json['contentDetails'] as Map<String, dynamic>? ?? {};
    final statistics = json['statistics'] as Map<String, dynamic>? ?? {};
    final thumbnails = snippet['thumbnails'] as Map<String, dynamic>? ?? {};

    final thumbnailUrl = thumbnails['maxres']?['url']?.toString() ??
        thumbnails['high']?['url']?.toString() ??
        thumbnails['medium']?['url']?.toString() ??
        thumbnails['default']?['url']?.toString() ??
        '';

    final publishedAtStr = snippet['publishedAt']?.toString();
    final publishedAt = publishedAtStr != null
        ? (DateTime.tryParse(publishedAtStr) ?? DateTime.now())
        : DateTime.now();

    final rawTags = snippet['tags'];
    final tags = rawTags is List
        ? rawTags.map((e) => e.toString()).toList()
        : <String>[];

    return VideoModel(
      id: videoId,
      title: snippet['title']?.toString() ?? '',
      description: snippet['description']?.toString() ?? '',
      channelId: snippet['channelId']?.toString() ?? '',
      channelTitle: snippet['channelTitle']?.toString() ?? '',
      thumbnailUrl: thumbnailUrl,
      channelAvatarUrl: json['channelAvatarUrl']?.toString(),
      publishedAt: publishedAt,
      viewCount: statistics['viewCount']?.toString() ?? '0',
      likeCount: statistics['likeCount']?.toString() ?? '0',
      commentCount: statistics['commentCount']?.toString() ?? '0',
      duration: contentDetails['duration']?.toString() ?? '',
      categoryId: snippet['categoryId']?.toString() ?? '',
      tags: tags,
    );
  }

  /// General factory constructor that auto-detects response format.
  factory VideoModel.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('contentDetails') || json.containsKey('statistics')) {
      return VideoModel.fromVideoJson(json);
    }
    return VideoModel.fromSearchJson(json);
  }

  VideoModel copyWith({
    String? id,
    String? title,
    String? description,
    String? channelId,
    String? channelTitle,
    String? thumbnailUrl,
    String? channelAvatarUrl,
    DateTime? publishedAt,
    String? viewCount,
    String? likeCount,
    String? commentCount,
    String? duration,
    String? categoryId,
    List<String>? tags,
  }) {
    return VideoModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      channelId: channelId ?? this.channelId,
      channelTitle: channelTitle ?? this.channelTitle,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      channelAvatarUrl: channelAvatarUrl ?? this.channelAvatarUrl,
      publishedAt: publishedAt ?? this.publishedAt,
      viewCount: viewCount ?? this.viewCount,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      duration: duration ?? this.duration,
      categoryId: categoryId ?? this.categoryId,
      tags: tags ?? this.tags,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'channelId': channelId,
      'channelTitle': channelTitle,
      'thumbnailUrl': thumbnailUrl,
      'channelAvatarUrl': channelAvatarUrl,
      'publishedAt': publishedAt.toIso8601String(),
      'viewCount': viewCount,
      'likeCount': likeCount,
      'commentCount': commentCount,
      'duration': duration,
      'categoryId': categoryId,
      'tags': tags,
    };
  }

  @override
  String toString() {
    return 'VideoModel(id: $id, title: $title, channelTitle: $channelTitle)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VideoModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
