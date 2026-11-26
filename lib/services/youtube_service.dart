import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:mytube/constants/api_constants.dart';
import 'package:mytube/models/video_model.dart';
import 'package:mytube/models/channel_model.dart';
import 'package:mytube/models/comment_model.dart';

class YoutubeService {
  String? _nextPageToken;
  String? _searchNextPageToken;

  String? get nextPageToken => _nextPageToken;
  String? get searchNextPageToken => _searchNextPageToken;

  // In-memory cache sederhana untuk menghemat kuota YouTube Data API v3
  static final Map<String, List<VideoModel>> _cacheVideos = {};
  static final Map<String, String> _avatarCache = {};

  static void clearCache() {
    _cacheVideos.clear();
  }

  /// Video cadangan yang selalu bisa ditampilkan saat kuota API habis (429/403).
  static List<VideoModel> fallbackVideos() {
    const items = <List<String>>[
      ['dQw4w9WgXcQ', 'Rick Astley - Never Gonna Give You Up', 'Rick Astley', 'PT3M33S'],
      ['jNQXAC9IVRw', 'Me at the zoo', 'jawed', 'PT19S'],
      ['9bZkp7q19f0', 'PSY - GANGNAM STYLE', 'officialpsy', 'PT4M13S'],
      ['kJQP7kiw5Fk', 'Luis Fonsi - Despacito', 'Luis Fonsi', 'PT4M42S'],
      ['JGwWNGJdvx8', 'Ed Sheeran - Shape of You', 'Ed Sheeran', 'PT4M24S'],
      ['OPf0YbXqDm0', 'Mark Ronson - Uptown Funk', 'Mark Ronson', 'PT4M31S'],
      ['fJ9rUzIMcZQ', 'Queen - Bohemian Rhapsody', 'Queen Official', 'PT5M59S'],
      ['hT_nvWreIhg', 'OneRepublic - Counting Stars', 'OneRepublic', 'PT4M44S'],
    ];

    return items
        .map((item) => VideoModel(
              id: item[0],
              title: item[1],
              description: '',
              channelId: '',
              channelTitle: item[2],
              thumbnailUrl: 'https://i.ytimg.com/vi/${item[0]}/hqdefault.jpg',
              publishedAt: DateTime.now(),
              viewCount: '1000000',
              likeCount: '10000',
              duration: item[3],
            ))
        .toList();
  }

  // Fetch feed personalisasi untuk akun pengguna
  Future<List<VideoModel>> fetchPersonalizedFeed({
    String? accessToken,
    List<String> keywords = const [],
    List<String> channelIds = const [],
    String? accountName,
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) {
      clearCache();
    }

    final List<VideoModel> results = [];
    final Set<String> seenIds = {};

    void addUnique(List<VideoModel> list) {
      for (var v in list) {
        if (v.id.isNotEmpty && !seenIds.contains(v.id)) {
          seenIds.add(v.id);
          results.add(v);
        }
      }
    }

    // 1. Jika ada access token resmi Google, coba ambil subscription nyata pengguna
    if (accessToken != null && accessToken.startsWith('ya29')) {
      try {
        final subsResponse = await http.get(
          Uri.parse('${ApiConstants.subscriptionsEndpoint}?part=snippet&mine=true&maxResults=10'),
          headers: {'Authorization': 'Bearer $accessToken'},
        );
        if (subsResponse.statusCode == 200) {
          final data = json.decode(subsResponse.body) as Map<String, dynamic>;
          final items = data['items'] as List<dynamic>? ?? [];
          for (var item in items.take(4)) {
            final resourceId = item['snippet']?['resourceId'] as Map<String, dynamic>?;
            final chId = resourceId?['channelId']?.toString();
            if (chId != null) {
              final chVideos = await searchVideos('channel:$chId');
              addUnique(chVideos);
            }
          }
        }
      } catch (_) {}
    }

    // 2. Jika ada keyword riwayat tontonan akun Google
    if (keywords.isNotEmpty) {
      for (var kw in keywords.take(3)) {
        try {
          final related = await searchVideos(kw);
          addUnique(related.take(5).toList());
        } catch (_) {}
      }
    }

    // 3. Rekomendasi personalisasi multi-kategori (Gaming, Tech, Entertainment, Comedy, Music)
    // Menggunakan videoCategoryId resmi YouTube v3: sangat cepat, hemat kuota, dan selalu berhasil
    final List<String> availableCategories = ['20', '24', '28', '23', '10', '1'];
    availableCategories.shuffle();

    for (var catId in availableCategories.take(3)) {
      try {
        final catVideos = await fetchTrendingVideos(categoryId: catId);
        addUnique(catVideos.take(7).toList());
      } catch (_) {}
    }

    // 4. Campur dengan video pencarian kreator trending jika kuota mengizinkan
    try {
      final discoveryQueries = ['kreator viral indonesia', 'podcast indonesia', 'gadget teknologi'];
      discoveryQueries.shuffle();
      final vids = await searchVideos(discoveryQueries.first);
      addUnique(vids.take(5).toList());
    } catch (_) {}

    // 5. Fallback jika masih kurang dari 12 video
    if (results.length < 12) {
      try {
        final trending = await fetchTrendingVideos();
        addUnique(trending);
      } catch (_) {}
    }

    // Acak sedikit urutan hasil agar antrian beranda terasa dinamis seperti algoritma YouTube asli
    results.shuffle();

    return results;
  }

  // Wrapper HTTP get dengan penanganan rotasi Key otomatis saat kuota limit (HTTP 403)
  Future<http.Response> _getWithKeyRotation(String baseUrl, Map<String, String> params) async {
    params['key'] = ApiConstants.activeApiKey;
    var uri = Uri.parse(baseUrl).replace(queryParameters: params);
    var response = await http.get(uri);

    // Jika quota exceeded (403/429), coba switch ke API key cadangan jika ada
    if ((response.statusCode == 403 || response.statusCode == 429) &&
        ApiConstants.rotateToNextKey()) {
      params['key'] = ApiConstants.activeApiKey;
      uri = Uri.parse(baseUrl).replace(queryParameters: params);
      response = await http.get(uri);
    }
    return response;
  }

  // Fetch trending/popular videos
  Future<List<VideoModel>> fetchTrendingVideos({String? pageToken, String? categoryId}) async {
    final cacheKey = 'trending_${categoryId ?? "all"}_${pageToken ?? "first"}';
    if (_cacheVideos.containsKey(cacheKey) && _cacheVideos[cacheKey]!.isNotEmpty) {
      return _cacheVideos[cacheKey]!;
    }

    final params = <String, String>{
      'part': 'snippet,statistics,contentDetails',
      'chart': 'mostPopular',
      'regionCode': 'ID',
      'maxResults': ApiConstants.maxResults.toString(),
    };
    if (categoryId != null && categoryId.isNotEmpty && categoryId != '0') {
      params['videoCategoryId'] = categoryId;
    }
    if (pageToken != null && pageToken.isNotEmpty) {
      params['pageToken'] = pageToken;
    }

    final response = await _getWithKeyRotation(ApiConstants.videosUrl, params);

    if (response.statusCode == 200) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      _nextPageToken = data['nextPageToken']?.toString();

      final List<VideoModel> videos = [];
      for (var item in (data['items'] as List<dynamic>? ?? [])) {
        videos.add(VideoModel.fromVideoJson(item as Map<String, dynamic>));
      }
      _cacheVideos[cacheKey] = videos;
      return videos;
    } else if (response.statusCode == 429 || response.statusCode == 403) {
      final fallback = fallbackVideos();
      _cacheVideos[cacheKey] = fallback;
      return fallback;
    } else {
      throw Exception('Failed to fetch trending videos: ${response.statusCode}');
    }
  }

  // Search videos
  Future<List<VideoModel>> searchVideos(String query, {String? pageToken}) async {
    final cacheKey = 'search_${query}_${pageToken ?? "first"}';
    if (_cacheVideos.containsKey(cacheKey) && _cacheVideos[cacheKey]!.isNotEmpty) {
      return _cacheVideos[cacheKey]!;
    }

    final params = <String, String>{
      'part': 'snippet',
      'q': query,
      'type': 'video',
      'maxResults': ApiConstants.maxResults.toString(),
    };
    if (pageToken != null && pageToken.isNotEmpty) {
      params['pageToken'] = pageToken;
    }

    final response = await _getWithKeyRotation(ApiConstants.searchUrl, params);

    if (response.statusCode == 200) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      _searchNextPageToken = data['nextPageToken']?.toString();

      final List<VideoModel> videos = [];
      for (var item in (data['items'] as List<dynamic>? ?? [])) {
        videos.add(VideoModel.fromSearchJson(item as Map<String, dynamic>));
      }

      // Enrich with stats
      if (videos.isNotEmpty) {
        final videoIds = videos.map((v) => v.id).where((id) => id.isNotEmpty).join(',');
        if (videoIds.isNotEmpty) {
          final enriched = await _enrichVideos(videoIds, videos);
          _cacheVideos[cacheKey] = enriched;
          return enriched;
        }
      }
      _cacheVideos[cacheKey] = videos;
      return videos;
    } else if (response.statusCode == 429 || response.statusCode == 403) {
      final fallback = fallbackVideos();
      _cacheVideos[cacheKey] = fallback;
      return fallback;
    } else {
      throw Exception('Failed to search videos: ${response.statusCode}');
    }
  }

  // Enrich video models with statistics & contentDetails
  Future<List<VideoModel>> _enrichVideos(String videoIds, List<VideoModel> baseVideos) async {
    final params = <String, String>{
      'part': 'statistics,contentDetails',
      'id': videoIds,
    };

    final response = await _getWithKeyRotation(ApiConstants.videosUrl, params);

    if (response.statusCode == 200) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      final items = data['items'] as List<dynamic>? ?? [];

      final statsMap = <String, Map<String, dynamic>>{};
      for (var item in items) {
        final id = item['id']?.toString() ?? '';
        statsMap[id] = item as Map<String, dynamic>;
      }

      return baseVideos.map((video) {
        if (statsMap.containsKey(video.id)) {
          final item = statsMap[video.id]!;
          final stats = item['statistics'] as Map<String, dynamic>? ?? {};
          final content = item['contentDetails'] as Map<String, dynamic>? ?? {};

          return video.copyWith(
            viewCount: stats['viewCount']?.toString(),
            likeCount: stats['likeCount']?.toString(),
            commentCount: stats['commentCount']?.toString(),
            duration: content['duration']?.toString(),
          );
        }
        return video;
      }).toList();
    }
    return baseVideos;
  }

  // Fetch channel details
  Future<ChannelModel> fetchChannelDetails(String channelId) async {
    final params = <String, String>{
      'part': 'snippet,statistics,contentDetails,brandingSettings',
      'id': channelId,
    };

    final response = await _getWithKeyRotation(ApiConstants.channelsUrl, params);

    if (response.statusCode == 200) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      final items = data['items'] as List<dynamic>? ?? [];
      if (items.isNotEmpty) {
        return ChannelModel.fromJson(items[0] as Map<String, dynamic>);
      }
      throw Exception('Channel not found');
    } else {
      throw Exception('Failed to fetch channel: ${response.statusCode}');
    }
  }

  // Fetch many channel avatars in one batched request (max 50 ids per call).
  // Returns a map of channelId -> avatar URL. Cached in memory.
  Future<Map<String, String>> fetchChannelAvatars(List<String> channelIds) async {
    final result = <String, String>{};
    final missing = <String>[];

    for (final id in channelIds) {
      if (id.isEmpty) continue;
      final cached = _avatarCache[id];
      if (cached != null) {
        result[id] = cached;
      } else if (!missing.contains(id)) {
        missing.add(id);
      }
    }

    const chunkSize = 50;
    for (var i = 0; i < missing.length; i += chunkSize) {
      final end = (i + chunkSize < missing.length) ? i + chunkSize : missing.length;
      final chunk = missing.sublist(i, end);
      try {
        final params = <String, String>{
          'part': 'snippet',
          'id': chunk.join(','),
        };

        final response = await _getWithKeyRotation(ApiConstants.channelsUrl, params);
        if (response.statusCode != 200) continue;

        final data = json.decode(response.body) as Map<String, dynamic>;
        for (final item in (data['items'] as List<dynamic>? ?? [])) {
          final id = item['id']?.toString() ?? '';
          if (id.isEmpty) continue;
          final snippet = item['snippet'] as Map<String, dynamic>? ?? {};
          final thumbnails = snippet['thumbnails'] as Map<String, dynamic>? ?? {};
          final avatar = thumbnails['medium']?['url']?.toString() ??
              thumbnails['high']?['url']?.toString() ??
              thumbnails['default']?['url']?.toString() ??
              '';
          if (avatar.isNotEmpty) {
            _avatarCache[id] = avatar;
            result[id] = avatar;
          }
        }
      } catch (_) {}
    }

    return result;
  }

  // Fetch a single channel avatar URL with in-memory caching
  Future<String> fetchChannelAvatar(String channelId) async {
    if (channelId.isEmpty) return '';
    if (_avatarCache.containsKey(channelId)) {
      return _avatarCache[channelId]!;
    }
    final avatars = await fetchChannelAvatars([channelId]);
    return avatars[channelId] ?? '';
  }

  // Fetch channel videos by playlist ID
  Future<List<VideoModel>> fetchChannelVideos(String playlistId, {String? pageToken}) async {
    final params = <String, String>{
      'part': 'snippet',
      'playlistId': playlistId,
      'maxResults': ApiConstants.maxResults.toString(),
    };
    if (pageToken != null && pageToken.isNotEmpty) {
      params['pageToken'] = pageToken;
    }

    final response = await _getWithKeyRotation(ApiConstants.playlistItemsUrl, params);

    if (response.statusCode == 200) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      final List<VideoModel> videos = [];

      for (var item in (data['items'] as List<dynamic>? ?? [])) {
        final snippet = item['snippet'] as Map<String, dynamic>? ?? {};
        final resId = snippet['resourceId'] as Map<String, dynamic>? ?? {};
        final thumbs = snippet['thumbnails'] as Map<String, dynamic>? ?? {};
        final high = thumbs['high'] as Map<String, dynamic>? ?? {};
        final medium = thumbs['medium'] as Map<String, dynamic>? ?? {};
        final def = thumbs['default'] as Map<String, dynamic>? ?? {};
        final thumb = high['url'] ?? medium['url'] ?? def['url'] ?? '';
        final pubStr = snippet['publishedAt']?.toString();

        videos.add(VideoModel(
          id: resId['videoId']?.toString() ?? '',
          title: snippet['title']?.toString() ?? '',
          description: snippet['description']?.toString() ?? '',
          channelId: snippet['channelId']?.toString() ?? '',
          channelTitle: snippet['channelTitle']?.toString() ?? '',
          thumbnailUrl: thumb,
          publishedAt: pubStr != null ? (DateTime.tryParse(pubStr) ?? DateTime.now()) : DateTime.now(),
        ));
      }

      if (videos.isNotEmpty) {
        final videoIds = videos.map((v) => v.id).where((id) => id.isNotEmpty).join(',');
        if (videoIds.isNotEmpty) {
          return await _enrichVideos(videoIds, videos);
        }
      }
      return videos;
    } else {
      throw Exception('Failed to fetch channel videos');
    }
  }

  // Fetch comments
  Future<List<CommentModel>> fetchComments(String videoId, {String? pageToken}) async {
    final params = <String, String>{
      'part': 'snippet',
      'videoId': videoId,
      'maxResults': '20',
      'order': 'relevance',
    };
    if (pageToken != null && pageToken.isNotEmpty) {
      params['pageToken'] = pageToken;
    }

    final response = await _getWithKeyRotation(ApiConstants.commentThreadsUrl, params);

    if (response.statusCode == 200) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      return (data['items'] as List<dynamic>? ?? [])
          .map((item) => CommentModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } else {
      throw Exception('Failed to fetch comments');
    }
  }

  // Fetch YouTube Shorts
  Future<List<VideoModel>> fetchShorts({String? pageToken}) async {
    final cacheKey = 'shorts_${pageToken ?? "first"}';
    if (_cacheVideos.containsKey(cacheKey) && _cacheVideos[cacheKey]!.isNotEmpty) {
      return _cacheVideos[cacheKey]!;
    }

    final params = <String, String>{
      'part': 'snippet',
      'q': '#shorts trending indonesia OR #shorts viral',
      'type': 'video',
      'videoDuration': 'short',
      'regionCode': 'ID',
      'maxResults': '25',
    };
    if (pageToken != null && pageToken.isNotEmpty) {
      params['pageToken'] = pageToken;
    }

    final response = await _getWithKeyRotation(ApiConstants.searchUrl, params);
    if (response.statusCode == 200) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      final List<VideoModel> shorts = [];
      for (var item in (data['items'] as List<dynamic>? ?? [])) {
        shorts.add(VideoModel.fromSearchJson(item as Map<String, dynamic>));
      }
      if (shorts.isNotEmpty) {
        final ids = shorts.map((s) => s.id).where((id) => id.isNotEmpty).join(',');
        if (ids.isNotEmpty) {
          final enriched = await _enrichVideos(ids, shorts);
          _cacheVideos[cacheKey] = enriched;
          return enriched;
        }
      }
      _cacheVideos[cacheKey] = shorts;
      return shorts;
    } else {
      return [];
    }
  }

  // Fetch related videos (dengan fallback query search karena relatedToVideoId dideprecate oleh YouTube v3)
  Future<List<VideoModel>> fetchRelatedVideos(String videoId, {String? queryHint}) async {
    final params = <String, String>{
      'part': 'snippet',
      'relatedToVideoId': videoId,
      'type': 'video',
      'maxResults': '15',
    };

    var response = await _getWithKeyRotation(ApiConstants.searchUrl, params);

    // Jika response 400 (karena relatedToVideoId deprecated di v3), gunakan keyword queryHint
    if (response.statusCode != 200 && queryHint != null && queryHint.trim().isNotEmpty) {
      final cleanQuery = queryHint.split('|').first.split('-').first.trim();
      final fallbackParams = <String, String>{
        'part': 'snippet',
        'q': cleanQuery,
        'type': 'video',
        'maxResults': '15',
      };
      response = await _getWithKeyRotation(ApiConstants.searchUrl, fallbackParams);
    }

    if (response.statusCode == 200) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      final List<VideoModel> videos = [];
      for (var item in (data['items'] as List<dynamic>? ?? [])) {
        videos.add(VideoModel.fromSearchJson(item as Map<String, dynamic>));
      }
      if (videos.isNotEmpty) {
        final videoIds = videos.map((v) => v.id).where((id) => id.isNotEmpty).join(',');
        if (videoIds.isNotEmpty) {
          return await _enrichVideos(videoIds, videos);
        }
      }
      return videos;
    } else {
      return [];
    }
  }

  // Fetch video by ID
  Future<VideoModel> fetchVideoById(String videoId) async {
    final params = <String, String>{
      'part': 'snippet,statistics,contentDetails',
      'id': videoId,
    };

    final response = await _getWithKeyRotation(ApiConstants.videosUrl, params);

    if (response.statusCode == 200) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      final items = data['items'] as List<dynamic>? ?? [];
      if (items.isNotEmpty) {
        return VideoModel.fromVideoJson(items[0] as Map<String, dynamic>);
      }
      throw Exception('Video not found');
    } else {
      throw Exception('Failed to fetch video');
    }
  }
}
