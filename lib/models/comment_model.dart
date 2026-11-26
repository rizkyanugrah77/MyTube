class CommentModel {
  final String id;
  final String authorName;
  final String authorAvatarUrl;
  final String text;
  final int likeCount;
  final DateTime publishedAt;
  final int replyCount;

  // Convenience getters for compatibility
  String get authorDisplayName => authorName;
  String get authorProfileImageUrl => authorAvatarUrl;
  String get textDisplay => text;

  const CommentModel({
    required this.id,
    required this.authorName,
    required this.authorAvatarUrl,
    required this.text,
    this.likeCount = 0,
    required this.publishedAt,
    this.replyCount = 0,
  });

  /// Factory constructor to parse YouTube CommentThread API response (commentThreads.list).
  /// Parses `snippet.topLevelComment.snippet`.
  factory CommentModel.fromJson(Map<String, dynamic> json) {
    final threadSnippet = json['snippet'] as Map<String, dynamic>? ?? {};
    final topLevelComment = threadSnippet['topLevelComment'] as Map<String, dynamic>?;

    // Parse nested comment snippet from snippet.topLevelComment.snippet
    final Map<String, dynamic> commentSnippet;
    if (topLevelComment != null && topLevelComment['snippet'] is Map<String, dynamic>) {
      commentSnippet = topLevelComment['snippet'] as Map<String, dynamic>;
    } else {
      commentSnippet = threadSnippet;
    }

    final id = topLevelComment?['id']?.toString() ??
        json['id']?.toString() ??
        '';

    final authorName = commentSnippet['authorDisplayName']?.toString() ??
        json['authorName']?.toString() ??
        '';

    final authorAvatarUrl = commentSnippet['authorProfileImageUrl']?.toString() ??
        json['authorAvatarUrl']?.toString() ??
        '';

    final text = commentSnippet['textDisplay']?.toString() ??
        commentSnippet['textOriginal']?.toString() ??
        json['text']?.toString() ??
        '';

    final rawLikeCount = commentSnippet['likeCount'] ?? json['likeCount'];
    final likeCount = rawLikeCount is int
        ? rawLikeCount
        : int.tryParse(rawLikeCount?.toString() ?? '0') ?? 0;

    final publishedAtStr = commentSnippet['publishedAt']?.toString() ??
        json['publishedAt']?.toString();
    final publishedAt = publishedAtStr != null
        ? (DateTime.tryParse(publishedAtStr) ?? DateTime.now())
        : DateTime.now();

    final rawReplyCount = threadSnippet['totalReplyCount'] ?? json['replyCount'];
    final replyCount = rawReplyCount is int
        ? rawReplyCount
        : int.tryParse(rawReplyCount?.toString() ?? '0') ?? 0;

    return CommentModel(
      id: id,
      authorName: authorName,
      authorAvatarUrl: authorAvatarUrl,
      text: text,
      likeCount: likeCount,
      publishedAt: publishedAt,
      replyCount: replyCount,
    );
  }

  CommentModel copyWith({
    String? id,
    String? authorName,
    String? authorAvatarUrl,
    String? text,
    int? likeCount,
    DateTime? publishedAt,
    int? replyCount,
  }) {
    return CommentModel(
      id: id ?? this.id,
      authorName: authorName ?? this.authorName,
      authorAvatarUrl: authorAvatarUrl ?? this.authorAvatarUrl,
      text: text ?? this.text,
      likeCount: likeCount ?? this.likeCount,
      publishedAt: publishedAt ?? this.publishedAt,
      replyCount: replyCount ?? this.replyCount,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'authorName': authorName,
      'authorAvatarUrl': authorAvatarUrl,
      'text': text,
      'likeCount': likeCount,
      'publishedAt': publishedAt.toIso8601String(),
      'replyCount': replyCount,
    };
  }

  @override
  String toString() {
    return 'CommentModel(id: $id, authorName: $authorName, likeCount: $likeCount, replyCount: $replyCount)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CommentModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
