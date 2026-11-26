import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mytube/models/video_model.dart';
import 'package:mytube/services/session_service.dart';

class AuthProvider extends ChangeNotifier {
  String? _accessToken;
  bool _isLoading = false;
  String? _loginError;

  // Profil pengguna (default null saat belum login)
  bool _isCustomUser = false;
  String? _customName;
  String? _customEmail;
  String? _customPhotoUrl;
  bool _isGooglePlaySynced = false;
  DateTime? _lastSyncTime;

  // Riwayat tontonan
  List<VideoModel> _watchHistory = [];

  String? get accessToken => _accessToken;
  bool get isLoading => _isLoading;
  String? get loginError => _loginError;
  bool get isSignedIn => _customEmail != null && _customEmail!.isNotEmpty;
  bool get isGooglePlaySynced => _isGooglePlaySynced;
  DateTime? get lastSyncTime => _lastSyncTime;
  String get displayName => _customName ?? '';
  String get email => _customEmail ?? '';
  String get handle => email.isNotEmpty ? '@${email.split('@').first}' : '';
  String? get photoUrl => _customPhotoUrl;
  List<VideoModel> get watchHistory => _watchHistory;

  SessionService get session => SessionService.instance;

  AuthProvider() {
    _initAuth();
  }

  Future<void> _initAuth() async {
    await SessionService.instance.init();
    await _loadLocalHistory();
    await _loadSavedUser();
  }

  void _initSampleHistory() {
    _watchHistory = [
      VideoModel(
        id: 'dQw4w9WgXcQ',
        title: 'YOUNG AVENGERS (CHAMPIONS) TERBENTUK DI AVENGERS DOOMSDAY',
        description: 'Pembahasan lengkap trailer Avengers Doomsday',
        channelId: 'UCkeramagz',
        channelTitle: 'keramagz',
        thumbnailUrl:
            'https://images.unsplash.com/photo-1536440136628-849c177e76a1?w=600&fit=crop',
        publishedAt: DateTime.now().subtract(const Duration(minutes: 51)),
        viewCount: '2700',
        likeCount: '176',
        duration: 'PT12M42S',
      ),
      VideoModel(
        id: 'shorts_sample_1',
        title: 'Shorts',
        description: 'Shorts viral terpopuler',
        channelId: 'UCshorts',
        channelTitle: 'Shorts',
        thumbnailUrl:
            'https://images.unsplash.com/photo-1563245372-f21724e3856d?w=600&fit=crop',
        publishedAt: DateTime.now().subtract(const Duration(hours: 3)),
        viewCount: '6',
        duration: 'PT45S',
      ),
      VideoModel(
        id: 'kuliner_sample_1',
        title: 'KAKINYA AYAM UDAH ENAK BANGET BIKIN NAGIH',
        description: 'Kuliner malam legendaris kaki ayam',
        channelId: 'UCkuliner',
        channelTitle: 'Jejak Kuliner',
        thumbnailUrl:
            'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?w=600&fit=crop',
        publishedAt: DateTime.now().subtract(const Duration(hours: 12)),
        viewCount: '52000',
        duration: 'PT50M15S',
      ),
    ];
  }

  Future<bool> authenticateAndSync({
    required String email,
    required String password,
    String? name,
    String? photoUrl,
  }) async {
    _isLoading = true;
    _loginError = null;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 600));

    final resolvedName = name != null && name.trim().isNotEmpty
        ? name.trim()
        : (email.contains('@')
            ? email.split('@').first.replaceAll(RegExp(r'[._]'), ' ')
            : 'Rizky Anugrah');
    final formattedName = resolvedName.isNotEmpty
        ? '${resolvedName[0].toUpperCase()}${resolvedName.substring(1)}'
        : 'Rizky Anugrah';

    final resolvedPhoto = photoUrl ??
        'https://ui-avatars.com/api/?name=${Uri.encodeComponent(formattedName)}&background=0F9D58&color=fff&size=128';

    _isCustomUser = true;
    _customName = formattedName;
    _customEmail = email;
    _customPhotoUrl = resolvedPhoto;
    _isGooglePlaySynced = true;
    _lastSyncTime = DateTime.now();
    _accessToken = 'gps_auth_${DateTime.now().millisecondsSinceEpoch}';

    await SessionService.instance.applyGoogleSession(
      userId: 'gps_${email.hashCode.abs()}',
      email: email,
      displayName: formattedName,
      accessToken: _accessToken,
    );

    _isLoading = false;

    await _saveUser(
      name: formattedName,
      email: email,
      photo: resolvedPhoto,
      isGooglePlaySynced: true,
    );

    notifyListeners();
    return true;
  }

  Future<void> syncGoogleAccount({
    required String email,
    String? name,
    String? photoUrl,
  }) async {
    await authenticateAndSync(
        email: email, password: '', name: name, photoUrl: photoUrl);
  }

  Future<void> syncWithGooglePlayServices() async {
    _isLoading = true;
    notifyListeners();

    try {
      _lastSyncTime = DateTime.now();
      _isGooglePlaySynced = true;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('last_sync_time', _lastSyncTime!.toIso8601String());
    } catch (_) {}

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loginAs({required String name, required String email}) async {
    await syncGoogleAccount(email: email, name: name);
  }

  Future<void> _saveUser({
    required String name,
    required String email,
    required String photo,
    bool isGooglePlaySynced = true,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('is_logged_in', true);
      await prefs.setString('saved_user_name', name);
      await prefs.setString('saved_user_email', email);
      await prefs.setString('saved_user_photo', photo);
      await prefs.setBool('is_google_play_synced', isGooglePlaySynced);
      if (_lastSyncTime != null) {
        await prefs.setString(
            'last_sync_time', _lastSyncTime!.toIso8601String());
      }
    } catch (_) {}
  }

  Future<void> _loadSavedUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn = prefs.getBool('is_logged_in') ?? false;
      if (!isLoggedIn) {
        _isCustomUser = false;
        _customName = null;
        _customEmail = null;
        _customPhotoUrl = null;
        notifyListeners();
        return;
      }

      final name = prefs.getString('saved_user_name');
      final email = prefs.getString('saved_user_email');
      final photo = prefs.getString('saved_user_photo');
      final synced = prefs.getBool('is_google_play_synced') ?? false;
      final lastSyncStr = prefs.getString('last_sync_time');

      if (email != null && email.isNotEmpty) {
        _isCustomUser = true;
        _customName = name ?? '';
        _customEmail = email;
        _customPhotoUrl = photo;
        _isGooglePlaySynced = synced;
        if (lastSyncStr != null) {
          _lastSyncTime = DateTime.tryParse(lastSyncStr);
        } else {
          _lastSyncTime = DateTime.now();
        }
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> signOut() async {
    await SessionService.instance.clearGoogleSession();
    _accessToken = null;
    _isCustomUser = false;
    _isGooglePlaySynced = false;
    _lastSyncTime = null;
    _customName = null;
    _customEmail = null;
    _customPhotoUrl = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_logged_in', false);
    await prefs.remove('saved_user_name');
    await prefs.remove('saved_user_email');
    await prefs.remove('saved_user_photo');
    await prefs.remove('is_google_play_synced');
    await prefs.remove('last_sync_time');
    notifyListeners();
  }

  Future<void> addToHistory(VideoModel video) async {
    _watchHistory.removeWhere((v) => v.id == video.id);
    _watchHistory.insert(0, video);

    if (_watchHistory.length > 50) {
      _watchHistory = _watchHistory.sublist(0, 50);
    }
    notifyListeners();
    await _saveLocalHistory();
  }

  Future<void> clearHistory() async {
    _watchHistory.clear();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('watch_history');
  }

  Future<void> _saveLocalHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final listJson = _watchHistory
          .map((v) => {
                'id': v.id,
                'title': v.title,
                'description': v.description,
                'channelId': v.channelId,
                'channelTitle': v.channelTitle,
                'thumbnailUrl': v.thumbnailUrl,
                'channelAvatarUrl': v.channelAvatarUrl,
                'viewCount': v.viewCount,
                'likeCount': v.likeCount,
                'duration': v.duration,
                'publishedAt': v.publishedAt.toIso8601String(),
              })
          .toList();
      await prefs.setString('watch_history', json.encode(listJson));
    } catch (_) {}
  }

  Future<void> _loadLocalHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('watch_history');
      if (raw != null) {
        final decoded = json.decode(raw) as List<dynamic>;
        _watchHistory = decoded.map((item) {
          final m = item as Map<String, dynamic>;
          return VideoModel(
            id: m['id'] ?? '',
            title: m['title'] ?? '',
            description: m['description'] ?? '',
            channelId: m['channelId'] ?? '',
            channelTitle: m['channelTitle'] ?? '',
            thumbnailUrl: m['thumbnailUrl'] ?? '',
            channelAvatarUrl: m['channelAvatarUrl'],
            viewCount: m['viewCount'],
            likeCount: m['likeCount'],
            duration: m['duration'],
            publishedAt: m['publishedAt'] != null
                ? DateTime.tryParse(m['publishedAt']) ?? DateTime.now()
                : DateTime.now(),
          );
        }).toList();
        notifyListeners();
      }
    } catch (_) {}
  }
}
