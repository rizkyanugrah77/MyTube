/// YouTube Data API v3 Constants & Multi-Key / Backup Support
class ApiConstants {
  ApiConstants._();

  /// Primary YouTube Data API v3 Key
  static const String apiKey = 'AIzaSyCrIL7RHNyuRE_EK4-pG7yBTcFE6OemvsI';

  /// Daftar cadangan API Key (jika satu key terkena limit/quota 10,000 units/day)
  /// Anda bisa menambahkan API Key tambahan dari project Google Cloud lain di sini.
  static final List<String> apiKeys = [
    apiKey,
    // Masukkan API key cadangan jika ada:
    // 'AIzaSy...',
  ];

  static int _currentKeyIndex = 0;

  /// Mendapatkan key yang sedang aktif
  static String get activeApiKey {
    if (apiKeys.isEmpty) return apiKey;
    return apiKeys[_currentKeyIndex % apiKeys.length];
  }

  /// Rotasi ke API key berikutnya jika kuota habis (Error 403 / quotaExceeded)
  static bool rotateToNextKey() {
    if (apiKeys.length <= 1) return false;
    _currentKeyIndex = (_currentKeyIndex + 1) % apiKeys.length;
    return true;
  }

  /// Base URL for YouTube Data API v3
  static const String baseUrl = 'https://www.googleapis.com/youtube/v3';

  /// Default pagination count per page
  static const int maxResults = 20;

  // Endpoint URLs
  static const String searchEndpoint = '$baseUrl/search';
  static const String videosEndpoint = '$baseUrl/videos';
  static const String channelsEndpoint = '$baseUrl/channels';
  static const String playlistsEndpoint = '$baseUrl/playlists';
  static const String playlistItemsEndpoint = '$baseUrl/playlistItems';
  static const String commentThreadsEndpoint = '$baseUrl/commentThreads';
  static const String commentsEndpoint = '$baseUrl/comments';
  static const String videoCategoriesEndpoint = '$baseUrl/videoCategories';
  static const String guideCategoriesEndpoint = '$baseUrl/guideCategories';
  static const String subscriptionsEndpoint = '$baseUrl/subscriptions';
  static const String activitiesEndpoint = '$baseUrl/activities';
  static const String captionsEndpoint = '$baseUrl/captions';

  // Endpoint URL Aliases for YoutubeService
  static const String searchUrl = searchEndpoint;
  static const String videosUrl = videosEndpoint;
  static const String channelsUrl = channelsEndpoint;
  static const String playlistItemsUrl = playlistItemsEndpoint;
  static const String commentThreadsUrl = commentThreadsEndpoint;

  // Common API Parts
  static const String partSnippet = 'snippet';
  static const String partContentDetails = 'contentDetails';
  static const String partStatistics = 'statistics';
  static const String partId = 'id';
  static const String partPlayer = 'player';
  static const String partBrandingSettings = 'brandingSettings';

  // Standard Combined Parts
  static const String videoStandardParts = 'snippet,contentDetails,statistics';
  static const String channelStandardParts = 'snippet,contentDetails,statistics,brandingSettings';
  static const String playlistStandardParts = 'snippet,contentDetails';
  static const String commentStandardParts = 'snippet';
}
