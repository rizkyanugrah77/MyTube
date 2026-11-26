import 'package:flutter/foundation.dart';
import 'package:mytube/models/video_model.dart';
import 'package:mytube/services/youtube_service.dart';

class VideoProvider extends ChangeNotifier {
  final YoutubeService _youtubeService = YoutubeService();

  List<VideoModel> _trendingVideos = [];
  List<VideoModel> _searchResults = [];
  List<VideoModel> _relatedVideos = [];
  bool _isLoading = false;
  bool _isSearching = false;
  bool _isLoadingMore = false;
  String _error = '';
  String _searchQuery = '';
  String _selectedCategory = 'All';

  List<VideoModel> _personalizedFeed = [];
  bool _isPersonalized = false;
  bool _isGoogleSynced = false;
  String _syncedAccountName = '';

  List<VideoModel> _shorts = [];
  bool _isLoadingShorts = false;

  List<VideoModel> get trendingVideos =>
      _isPersonalized && _personalizedFeed.isNotEmpty
          ? _personalizedFeed
          : _trendingVideos;
  List<VideoModel> get personalizedFeed => _personalizedFeed;
  List<VideoModel> get searchResults => _searchResults;
  List<VideoModel> get relatedVideos => _relatedVideos;
  List<VideoModel> get shorts => _shorts;
  bool get isLoadingShorts => _isLoadingShorts;
  bool get isLoading => _isLoading;
  bool get isSearching => _isSearching;
  bool get isLoadingMore => _isLoadingMore;
  String get error => _error;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  bool get isPersonalized => _isPersonalized;
  bool get isGoogleSynced => _isGoogleSynced;
  String get syncedAccountName => _syncedAccountName;

  /// Mengambil daftar video YouTube Shorts
  Future<void> fetchShorts() async {
    if (_shorts.isNotEmpty && !_isLoadingShorts) return;
    _isLoadingShorts = true;
    notifyListeners();

    try {
      final res = await _youtubeService.fetchShorts();
      if (res.isNotEmpty) {
        _shorts = res;
      }
    } catch (_) {}

    _isLoadingShorts = false;
    notifyListeners();

    await _loadAvatarsFor(_shorts);
  }

  /// Sinkronkan antrian beranda otomatis dengan akun Google pengguna
  Future<void> syncHomeFeedWithGoogleAccount({
    required bool isSignedIn,
    required String name,
    required String email,
    required List<VideoModel> watchHistory,
    String? accessToken,
    bool forceRefresh = false,
  }) async {
    if (!isSignedIn) {
      _isPersonalized = false;
      _isGoogleSynced = false;
      _syncedAccountName = '';
      if (_trendingVideos.isEmpty) {
        await fetchTrendingVideos();
      }
      notifyListeners();
      return;
    }

    _isGoogleSynced = true;
    _syncedAccountName = name;
    _isLoading = true;
    notifyListeners();

    if (forceRefresh) {
      YoutubeService.clearCache();
    }

    try {
      // 1. Ekstrak kata kunci dari riwayat tontonan akun
      final List<String> keywords = [];
      for (var watched in watchHistory.take(5)) {
        if (watched.title.isNotEmpty) {
          final cleanTitle = watched.title
              .replaceAll(RegExp(r'[^\w\s]'), ' ')
              .split(' ')
              .where((w) => w.length > 3)
              .take(3)
              .join(' ');
          if (cleanTitle.isNotEmpty) {
            keywords.add(cleanTitle);
          }
        }
        if (watched.channelTitle.isNotEmpty) {
          keywords.add(watched.channelTitle);
        }
      }

      // 2. Ambil feed personalisasi multi-kategori dinamis untuk akun Google
      final feed = await _youtubeService.fetchPersonalizedFeed(
        accessToken: accessToken,
        keywords: keywords,
        accountName: name,
        forceRefresh: forceRefresh,
      );

      if (feed.isNotEmpty) {
        _personalizedFeed = feed;
        _isPersonalized = true;
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error syncHomeFeedWithGoogleAccount: $e');
      }
    }

    _isLoading = false;
    notifyListeners();

    // Muat avatar channel untuk feed personalisasi
    await _loadAvatarsFor(_personalizedFeed);

    // Muat juga YouTube Shorts untuk shelf beranda
    fetchShorts();
  }

  // Bangun rekomendasi video personalisasi berdasarkan riwayat tontonan akun
  Future<void> buildPersonalizedFeed(List<VideoModel> history) async {
    await syncHomeFeedWithGoogleAccount(
      isSignedIn: true,
      name: _syncedAccountName.isNotEmpty ? _syncedAccountName : 'Akun Google',
      email: '',
      watchHistory: history,
    );
  }

  void resetPersonalized() {
    _isPersonalized = false;
    _isGoogleSynced = false;
    notifyListeners();
  }

  final List<String> categories = [
    'All',
    'Music',
    'Gaming',
    'News',
    'Sports',
    'Education',
    'Entertainment',
    'Technology',
    'Comedy',
    'Film',
    'Howto',
  ];

  /// Pemetaan chip kategori ke videoCategoryId resmi YouTube.
  /// Endpoint `videos?chart=mostPopular` hanya memakai 1 unit kuota,
  /// berbeda dengan `search` yang memakai 100 unit dan rawan 429.
  static const Map<String, String> _categoryIds = {
    'Diviralkan': '0',
    'Game': '20',
    'Gaming': '20',
    'Podcast': '22',
    'Musik': '10',
    'Music': '10',
    'Berita': '25',
    'News': '25',
    'Olahraga': '17',
    'Sports': '17',
    'Film': '30',
    'Teknologi': '28',
    'Technology': '28',
    'Komedi': '23',
    'Comedy': '23',
    'Edukasi': '27',
    'Education': '27',
    'Hiburan': '24',
    'Entertainment': '24',
    'Howto': '26',
  };

  Future<void> fetchTrendingVideos({bool forceRefresh = false}) async {
    _isLoading = true;
    _error = '';
    notifyListeners();

    if (forceRefresh) {
      YoutubeService.clearCache();
    }

    try {
      _trendingVideos = await _youtubeService.fetchTrendingVideos();
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();

    // Muat avatar channel secara batch setelah feed tampil
    await _loadAvatarsFor(_trendingVideos);
  }

  /// Muat avatar channel untuk daftar video secara batch (hemat kuota),
  /// lalu perbarui item di list tersebut dan beri tahu listener.
  Future<void> _loadAvatarsFor(List<VideoModel> videos) async {
    final missing = <String>{};
    for (final video in videos) {
      if (video.channelId.isNotEmpty &&
          (video.channelAvatarUrl == null ||
              video.channelAvatarUrl!.isEmpty)) {
        missing.add(video.channelId);
      }
    }
    if (missing.isEmpty) return;

    final avatars = await _youtubeService.fetchChannelAvatars(missing.toList());
    if (avatars.isEmpty) return;

    bool changed = false;
    for (var i = 0; i < videos.length; i++) {
      final avatar = avatars[videos[i].channelId];
      if (avatar != null && avatar.isNotEmpty) {
        videos[i] = videos[i].copyWith(channelAvatarUrl: avatar);
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  Future<void> loadMoreTrending() async {
    if (_isLoadingMore || _youtubeService.nextPageToken == null) return;

    _isLoadingMore = true;
    notifyListeners();

    try {
      final moreVideos = await _youtubeService.fetchTrendingVideos(
        pageToken: _youtubeService.nextPageToken,
      );
      _trendingVideos.addAll(moreVideos);
    } catch (e) {
      _error = e.toString();
    }

    _isLoadingMore = false;
    notifyListeners();

    await _loadAvatarsFor(_trendingVideos);
  }

  Future<void> searchVideos(String query) async {
    if (query.trim().isEmpty) return;

    _searchQuery = query;
    _isSearching = true;
    _error = '';
    notifyListeners();

    try {
      _searchResults = await _youtubeService.searchVideos(query);
    } catch (e) {
      _error = e.toString();
    }

    _isSearching = false;
    notifyListeners();

    await _loadAvatarsFor(_searchResults);
  }

  Future<void> fetchRelatedVideos(String videoId) async {
    try {
      _relatedVideos = await _youtubeService.fetchRelatedVideos(videoId);
      notifyListeners();
      await _loadAvatarsFor(_relatedVideos);
    } catch (e) {
      _error = e.toString();
    }
  }

  void setCategory(String category) {
    if (category == 'All' || category == 'Semua') {
      _selectedCategory = 'All';
      notifyListeners();
      if (!_isPersonalized) {
        fetchTrendingVideos();
      }
    } else {
      fetchCategoryVideos(category);
    }
  }

  /// Memuat video kategori lewat endpoint trending (hemat kuota) dengan
  /// fallback ke cache/trending jika API mengembalikan 429/403.
  Future<void> fetchCategoryVideos(String category) async {
    _selectedCategory = category;
    _isLoading = true;
    _error = '';
    notifyListeners();

    final categoryId = _categoryIds[category] ?? '0';

    try {
      final videos = categoryId == '0'
          ? await _youtubeService.fetchTrendingVideos()
          : await _youtubeService.fetchTrendingVideos(categoryId: categoryId);

      if (videos.isNotEmpty) {
        _searchResults = videos;
      } else {
        _searchResults = await _fallbackCategoryVideos(categoryId);
      }
    } catch (_) {
      _searchResults = await _fallbackCategoryVideos(categoryId);
    }

    _isLoading = false;
    notifyListeners();

    await _loadAvatarsFor(_searchResults);
  }

  Future<List<VideoModel>> _fallbackCategoryVideos(String categoryId) async {
    try {
      final trending = await _youtubeService.fetchTrendingVideos();
      if (trending.isNotEmpty) return trending;
    } catch (_) {}

    if (_trendingVideos.isNotEmpty) return List.of(_trendingVideos);

    return YoutubeService.fallbackVideos();
  }

  void clearSearch() {
    _searchResults = [];
    _searchQuery = '';
    notifyListeners();
  }

  // Mini-player state management
  VideoModel? _miniPlayerVideo;
  bool _isMiniPlayerPlaying = true;

  VideoModel? get miniPlayerVideo => _miniPlayerVideo;
  bool get isMiniPlayerPlaying => _isMiniPlayerPlaying;

  void minimizeVideo(VideoModel video) {
    _miniPlayerVideo = video;
    _isMiniPlayerPlaying = true;
    notifyListeners();
  }

  void toggleMiniPlayerPlayback() {
    _isMiniPlayerPlaying = !_isMiniPlayerPlaying;
    notifyListeners();
  }

  void closeMiniPlayer() {
    _miniPlayerVideo = null;
    notifyListeners();
  }
}
