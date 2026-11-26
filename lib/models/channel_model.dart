class ChannelModel {
  final String id;
  final String title;
  final String description;
  final String thumbnailUrl;
  final String? bannerUrl;
  final String subscriberCount;
  final String videoCount;
  final String? uploadsPlaylistId;

  const ChannelModel({
    required this.id,
    required this.title,
    required this.description,
    required this.thumbnailUrl,
    this.bannerUrl,
    this.subscriberCount = '0',
    this.videoCount = '0',
    this.uploadsPlaylistId,
  });

  /// Factory constructor to parse YouTube Channel API response (channels.list)
  factory ChannelModel.fromJson(Map<String, dynamic> json) {
    String channelId = '';
    final idField = json['id'];
    if (idField is Map<String, dynamic>) {
      channelId = idField['channelId']?.toString() ?? '';
    } else if (idField is String) {
      channelId = idField;
    } else if (idField != null) {
      channelId = idField.toString();
    } else if (json['channelId'] != null) {
      channelId = json['channelId'].toString();
    }

    final snippet = json['snippet'] as Map<String, dynamic>? ?? {};
    final statistics = json['statistics'] as Map<String, dynamic>? ?? {};
    final contentDetails = json['contentDetails'] as Map<String, dynamic>? ?? {};
    final brandingSettings = json['brandingSettings'] as Map<String, dynamic>? ?? {};
    final relatedPlaylists = contentDetails['relatedPlaylists'] as Map<String, dynamic>? ?? {};

    final thumbnails = snippet['thumbnails'] as Map<String, dynamic>? ?? {};
    final thumbnailUrl = thumbnails['high']?['url']?.toString() ??
        thumbnails['medium']?['url']?.toString() ??
        thumbnails['default']?['url']?.toString() ??
        (json['thumbnailUrl']?.toString() ?? '');

    final bannerUrl = brandingSettings['image']?['bannerExternalUrl']?.toString() ??
        json['bannerUrl']?.toString();

    final uploadsPlaylistId = relatedPlaylists['uploads']?.toString() ??
        json['uploadsPlaylistId']?.toString();

    return ChannelModel(
      id: channelId,
      title: snippet['title']?.toString() ?? json['title']?.toString() ?? '',
      description: snippet['description']?.toString() ?? json['description']?.toString() ?? '',
      thumbnailUrl: thumbnailUrl,
      bannerUrl: bannerUrl,
      subscriberCount: statistics['subscriberCount']?.toString() ??
          json['subscriberCount']?.toString() ??
          '0',
      videoCount: statistics['videoCount']?.toString() ??
          json['videoCount']?.toString() ??
          '0',
      uploadsPlaylistId: uploadsPlaylistId,
    );
  }

  ChannelModel copyWith({
    String? id,
    String? title,
    String? description,
    String? thumbnailUrl,
    String? bannerUrl,
    String? subscriberCount,
    String? videoCount,
    String? uploadsPlaylistId,
  }) {
    return ChannelModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      bannerUrl: bannerUrl ?? this.bannerUrl,
      subscriberCount: subscriberCount ?? this.subscriberCount,
      videoCount: videoCount ?? this.videoCount,
      uploadsPlaylistId: uploadsPlaylistId ?? this.uploadsPlaylistId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'thumbnailUrl': thumbnailUrl,
      'bannerUrl': bannerUrl,
      'subscriberCount': subscriberCount,
      'videoCount': videoCount,
      'uploadsPlaylistId': uploadsPlaylistId,
    };
  }

  @override
  String toString() {
    return 'ChannelModel(id: $id, title: $title, subscriberCount: $subscriberCount)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ChannelModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
