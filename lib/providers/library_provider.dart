import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mytube/models/video_model.dart';

/// Menyimpan daftar video yang diunduh dan disimpan (Watch later) secara lokal.
class LibraryProvider extends ChangeNotifier {
  static const String _downloadsKey = 'downloaded_videos';
  static const String _savedKey = 'saved_videos';

  final List<VideoModel> _downloads = [];
  final List<VideoModel> _saved = [];

  List<VideoModel> get downloads => List.unmodifiable(_downloads);
  List<VideoModel> get saved => List.unmodifiable(_saved);

  LibraryProvider() {
    _load();
  }

  bool isDownloaded(String id) => _downloads.any((v) => v.id == id);
  bool isSaved(String id) => _saved.any((v) => v.id == id);

  Future<void> toggleDownload(VideoModel video) async {
    if (isDownloaded(video.id)) {
      _downloads.removeWhere((v) => v.id == video.id);
    } else {
      _downloads.insert(0, video);
    }
    notifyListeners();
    await _persist(_downloadsKey, _downloads);
  }

  Future<void> toggleSave(VideoModel video) async {
    if (isSaved(video.id)) {
      _saved.removeWhere((v) => v.id == video.id);
    } else {
      _saved.insert(0, video);
    }
    notifyListeners();
    await _persist(_savedKey, _saved);
  }

  Future<void> removeDownload(String id) async {
    _downloads.removeWhere((v) => v.id == id);
    notifyListeners();
    await _persist(_downloadsKey, _downloads);
  }

  Future<void> removeSaved(String id) async {
    _saved.removeWhere((v) => v.id == id);
    notifyListeners();
    await _persist(_savedKey, _saved);
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _downloads
        ..clear()
        ..addAll(_decode(prefs.getString(_downloadsKey)));
      _saved
        ..clear()
        ..addAll(_decode(prefs.getString(_savedKey)));
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _persist(String key, List<VideoModel> videos) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, json.encode(videos.map(_encode).toList()));
    } catch (_) {}
  }

  List<VideoModel> _decode(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    final decoded = json.decode(raw) as List<dynamic>;
    return decoded.map((item) {
      final m = item as Map<String, dynamic>;
      return VideoModel(
        id: m['id']?.toString() ?? '',
        title: m['title']?.toString() ?? '',
        description: m['description']?.toString() ?? '',
        channelId: m['channelId']?.toString() ?? '',
        channelTitle: m['channelTitle']?.toString() ?? '',
        thumbnailUrl: m['thumbnailUrl']?.toString() ?? '',
        channelAvatarUrl: m['channelAvatarUrl']?.toString(),
        publishedAt: m['publishedAt'] != null
            ? DateTime.tryParse(m['publishedAt'].toString()) ?? DateTime.now()
            : DateTime.now(),
        viewCount: m['viewCount']?.toString() ?? '0',
        likeCount: m['likeCount']?.toString() ?? '0',
        commentCount: m['commentCount']?.toString() ?? '0',
        duration: m['duration']?.toString() ?? '',
        categoryId: m['categoryId']?.toString() ?? '',
      );
    }).toList();
  }

  Map<String, dynamic> _encode(VideoModel v) => {
        'id': v.id,
        'title': v.title,
        'description': v.description,
        'channelId': v.channelId,
        'channelTitle': v.channelTitle,
        'thumbnailUrl': v.thumbnailUrl,
        'channelAvatarUrl': v.channelAvatarUrl,
        'publishedAt': v.publishedAt.toIso8601String(),
        'viewCount': v.viewCount,
        'likeCount': v.likeCount,
        'commentCount': v.commentCount,
        'duration': v.duration,
        'categoryId': v.categoryId,
      };
}
