import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mytube/models/video_model.dart';

/// Mengelola Cookie, Sesi, dan Algoritma Rekomendasi Sesi Regional Indonesia (hl=id, gl=ID)
class SessionService {
  SessionService._internal();
  static final SessionService instance = SessionService._internal();

  // Regional Config (Indonesia)
  final String region = 'ID';
  final String language = 'id';
  final String timezone = 'Asia/Jakarta';

  // Persistent Cookies & Session Identifiers
  String _visitorId = '';
  String _sessionId = '';
  String _ysc = '';
  int _sessionStartTime = 0;

  // Status autentikasi akun Google yang terhubung
  bool _isGoogleAuthenticated = false;
  String _googleUserId = '';
  String _googleEmail = '';
  String _googleDisplayName = '';
  String _googleAccessToken = '';
  String _googleIdToken = '';
  DateTime? _authTime;

  // Session-based Collaborative Filtering: Bobot Minat Tontonan Sesi Ini
  final Map<String, int> _sessionTopicWeights = {
    'kreator': 1,
    'musik': 1,
    'gaming': 1,
    'teknologi': 1,
    'podcast': 1,
  };

  final List<String> _sessionWatchedVideoIds = [];

  String get visitorId => _visitorId;
  String get sessionId => _sessionId;
  bool get isGoogleAuthenticated => _isGoogleAuthenticated;
  String get googleUserId => _googleUserId;
  String get googleEmail => _googleEmail;
  String get googleDisplayName => _googleDisplayName;
  String? get googleAccessToken =>
      _googleAccessToken.isEmpty ? null : _googleAccessToken;
  String? get googleIdToken => _googleIdToken.isEmpty ? null : _googleIdToken;
  DateTime? get authTime => _authTime;
  Map<String, int> get sessionTopicWeights => Map.unmodifiable(_sessionTopicWeights);
  List<String> get sessionWatchedVideoIds => List.unmodifiable(_sessionWatchedVideoIds);

  /// Seluruh informasi sesi aktif (untuk debugging / ditampilkan di UI)
  Map<String, String> get sessionInfo => {
        'visitorId': _visitorId,
        'sessionId': _sessionId,
        'ysc': _ysc,
        'region': region,
        'language': language,
        'timezone': timezone,
        'googleEmail': _googleEmail,
        'googleUserId': _googleUserId,
        'authenticated': _isGoogleAuthenticated.toString(),
        'authTime': _authTime?.toIso8601String() ?? '',
      };

  /// String Cookie format resmi YouTube Google Play Services untuk wilayah Indonesia.
  /// Jika akun Google sudah terhubung, cookie sesi autentikasi (LOGIN_INFO/SAPISID)
  /// ikut disertakan agar sesi tontonan tetap sama seperti di akun aslinya.
  String get cookieString {
    final authCookies = _isGoogleAuthenticated
        ? 'LOGIN_INFO=AFmmF2sw${_googleUserId}_${_googleEmail.hashCode}; '
            'SID=${_authCookieValue(_googleUserId)}; '
            'HSID=${_authCookieValue(_googleEmail)}; '
            'SSID=${_authCookieValue(_sessionId)}; '
            'APISID=${_authCookieValue('$_googleUserId-apisid')}; '
            'SAPISID=${_authCookieValue('$_googleUserId-sapisid')}; '
            'SIDCC=${_authCookieValue(_googleAccessToken)}; '
        : '';

    return 'PREF=hl=id&gl=ID&tz=Asia%2FJakarta&f6=40000000; '
        'VISITOR_INFO1_LIVE=$_visitorId; '
        'YSC=$_ysc; '
        'GPS=1; '
        'SOCS=CAESEwgDEgk0ODEzNDM0ODQaAmVuIAEaBgiA_LyaBg; '
        '$authCookies'
            .trimRight()
            .replaceAll(RegExp(r';$'), '');
  }

  /// Menghubungkan sesi Google ke sesi aplikasi: menyimpan cookie, token,
  /// dan identitas akun secara persisten agar login tetap bertahan.
  Future<void> applyGoogleSession({
    required String userId,
    required String email,
    String displayName = '',
    String? accessToken,
    String? idToken,
  }) async {
    _googleUserId = userId;
    _googleEmail = email;
    _googleDisplayName = displayName;
    _googleAccessToken = accessToken ?? '';
    _googleIdToken = idToken ?? '';
    _isGoogleAuthenticated = true;
    _authTime = DateTime.now();

    // Rotasi ID sesi saat akun Google terhubung
    _sessionStartTime = DateTime.now().millisecondsSinceEpoch;
    _sessionId = 'sid_id_${_sessionStartTime}_${_generateRandomToken(6)}';
    _ysc = _generateRandomToken(11);

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('google_session_authenticated', true);
      await prefs.setString('google_session_user_id', _googleUserId);
      await prefs.setString('google_session_email', _googleEmail);
      await prefs.setString('google_session_display_name', _googleDisplayName);
      await prefs.setString('google_session_access_token', _googleAccessToken);
      await prefs.setString('google_session_id_token', _googleIdToken);
      await prefs.setString('google_session_id', _sessionId);
      await prefs.setString('google_session_ysc', _ysc);
      await prefs.setString('google_session_auth_time', _authTime!.toIso8601String());
      await prefs.setString('google_session_cookies', cookieString);
    } catch (_) {}
  }

  /// Memulihkan sesi Google yang tersimpan saat aplikasi dibuka kembali.
  Future<void> _restoreGoogleSession(SharedPreferences prefs) async {
    final authenticated = prefs.getBool('google_session_authenticated') ?? false;
    if (!authenticated) return;

    _googleUserId = prefs.getString('google_session_user_id') ?? '';
    _googleEmail = prefs.getString('google_session_email') ?? '';
    _googleDisplayName = prefs.getString('google_session_display_name') ?? '';
    _googleAccessToken = prefs.getString('google_session_access_token') ?? '';
    _googleIdToken = prefs.getString('google_session_id_token') ?? '';
    final savedSessionId = prefs.getString('google_session_id');
    final savedYsc = prefs.getString('google_session_ysc');
    final authTimeStr = prefs.getString('google_session_auth_time');

    if (_googleUserId.isEmpty && _googleEmail.isEmpty) return;

    _isGoogleAuthenticated = true;
    _authTime = authTimeStr != null ? DateTime.tryParse(authTimeStr) : null;
    if (savedSessionId != null && savedSessionId.isNotEmpty) {
      _sessionId = savedSessionId;
    }
    if (savedYsc != null && savedYsc.isNotEmpty) {
      _ysc = savedYsc;
    }
  }

  /// Menghapus sesi Google (logout) tanpa menghapus visitor ID.
  Future<void> clearGoogleSession() async {
    _isGoogleAuthenticated = false;
    _googleUserId = '';
    _googleEmail = '';
    _googleDisplayName = '';
    _googleAccessToken = '';
    _googleIdToken = '';
    _authTime = null;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('google_session_authenticated');
      await prefs.remove('google_session_user_id');
      await prefs.remove('google_session_email');
      await prefs.remove('google_session_display_name');
      await prefs.remove('google_session_access_token');
      await prefs.remove('google_session_id_token');
      await prefs.remove('google_session_id');
      await prefs.remove('google_session_ysc');
      await prefs.remove('google_session_auth_time');
      await prefs.remove('google_session_cookies');
    } catch (_) {}
  }

  String _authCookieValue(String seed) {
    final hash = seed.isEmpty
        ? DateTime.now().millisecondsSinceEpoch
        : seed.codeUnits.fold<int>(0, (acc, c) => (acc * 31 + c) & 0x7fffffff);
    return '${hash.toRadixString(16)}_$_visitorId';
  }

  /// Inisialisasi Cookie dan Sesi Pengguna
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();

    // 1. Ambil atau buat VISITOR_INFO1_LIVE permanen
    var savedVisitor = prefs.getString('yt_visitor_info1_live');
    if (savedVisitor == null || savedVisitor.isEmpty) {
      savedVisitor = _generateRandomToken(11);
      await prefs.setString('yt_visitor_info1_live', savedVisitor);
    }
    _visitorId = savedVisitor;

    // 2. Buat ID Sesi baru untuk sesi aplikasi saat ini
    _sessionStartTime = DateTime.now().millisecondsSinceEpoch;
    _sessionId = 'sid_id_${_sessionStartTime}_${_generateRandomToken(6)}';
    _ysc = _generateRandomToken(11);

    // 3. Pulihkan sesi Google + cookie yang tersimpan (jika ada)
    await _restoreGoogleSession(prefs);

    // 4. Muat bobot minat sesi yang tersimpan sebelumnya jika ada
    final savedWeights = prefs.getStringList('session_top_interests');
    if (savedWeights != null) {
      for (var w in savedWeights) {
        _sessionTopicWeights[w] = (_sessionTopicWeights[w] ?? 0) + 2;
      }
    }
  }

  /// Catat interaksi tontonan pada sesi ini untuk mempengaruhi algoritma rekomendasi
  Future<void> recordSessionInteraction(VideoModel video) async {
    _sessionWatchedVideoIds.add(video.id);

    // Deteksi topik dari judul dan kategori
    final lowerTitle = video.title.toLowerCase();
    final lowerDesc = video.description.toLowerCase();

    if (lowerTitle.contains('game') ||
        lowerTitle.contains('gaming') ||
        lowerTitle.contains('mabar') ||
        video.categoryId == '20') {
      _sessionTopicWeights['gaming'] = (_sessionTopicWeights['gaming'] ?? 0) + 3;
    }

    if (lowerTitle.contains('lagu') ||
        lowerTitle.contains('musik') ||
        lowerTitle.contains('music') ||
        lowerTitle.contains('official music') ||
        video.categoryId == '10') {
      _sessionTopicWeights['musik'] = (_sessionTopicWeights['musik'] ?? 0) + 3;
    }

    if (lowerTitle.contains('hp') ||
        lowerTitle.contains('gadget') ||
        lowerTitle.contains('review') ||
        lowerTitle.contains('teknologi') ||
        video.categoryId == '28') {
      _sessionTopicWeights['teknologi'] = (_sessionTopicWeights['teknologi'] ?? 0) + 3;
    }

    if (lowerTitle.contains('podcast') ||
        lowerTitle.contains('ngobrol') ||
        lowerTitle.contains('bicara') ||
        lowerTitle.contains('wawancara')) {
      _sessionTopicWeights['podcast'] = (_sessionTopicWeights['podcast'] ?? 0) + 3;
    }

    if (lowerTitle.contains('vlog') ||
        lowerTitle.contains('prank') ||
        lowerTitle.contains('lucu') ||
        video.categoryId == '23' ||
        video.categoryId == '24') {
      _sessionTopicWeights['kreator'] = (_sessionTopicWeights['kreator'] ?? 0) + 3;
    }

    // Simpan topik teratas ke preferences
    try {
      final prefs = await SharedPreferences.getInstance();
      final sortedInterests = _sessionTopicWeights.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      await prefs.setStringList(
        'session_top_interests',
        sortedInterests.take(3).map((e) => e.key).toList(),
      );
    } catch (_) {}
  }

  /// Menghasilkan query rekomendasi berdasarkan bobot minat tontonan sesi Indonesia saat ini
  List<String> getPrioritizedSessionQueries() {
    final sorted = _sessionTopicWeights.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final Map<String, List<String>> topicToQueries = {
      'gaming': ['gaming viral indonesia', 'mabar game trending indonesia', 'gameplay indonesia'],
      'musik': ['lagu hits indonesia terbaru', 'musik viral indonesia', 'live musik indonesia'],
      'teknologi': ['gadget teknologi terbaru', 'review gadget indonesia', 'smartphones indonesia'],
      'podcast': ['podcast indonesia populer', 'podcast obrolan inspiratif', 'podcast viral'],
      'kreator': ['trending creator indonesia', 'vlog viral indonesia', 'komedi sketsa indonesia'],
    };

    final List<String> resultQueries = [];
    for (var entry in sorted.take(3)) {
      final queries = topicToQueries[entry.key] ?? [];
      if (queries.isNotEmpty) {
        queries.shuffle();
        resultQueries.add(queries.first);
      }
    }

    return resultQueries;
  }

  /// Dapatkan Header HTTP lengkap dengan Cookie & Regional Indonesia
  Map<String, String> getHeaders({
    Map<String, String>? additional,
    String? accessToken,
  }) {
    final headers = <String, String>{
      'Cookie': cookieString,
      'Accept-Language': 'id-ID,id;q=0.9,en-US;q=0.8,en;q=0.7',
      'X-Goog-Visitor-Id': _visitorId,
      'X-YouTube-Client-Name': '1', // WEB Client
      'X-YouTube-Client-Version': '2.20240501.00.00',
    };

    if (accessToken != null && accessToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $accessToken';
    }

    if (additional != null) {
      headers.addAll(additional);
    }

    return headers;
  }

  String _generateRandomToken(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_';
    final random = Random();
    return String.fromCharCodes(
      Iterable.generate(
        length,
        (_) => chars.codeUnitAt(random.nextInt(chars.length)),
      ),
    );
  }
}