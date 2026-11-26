import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import 'package:mytube/models/video_model.dart';

/// Pemutar audio/video latar yang tetap hidup saat halaman video dikecilkan,
/// sehingga pemutaran terus berjalan selama aplikasi berjalan.
class MusicPlayerProvider extends ChangeNotifier {
  YoutubePlayerController? _controller;
  StreamSubscription<YoutubePlayerValue>? _stateSub;
  Timer? _progressTimer;
  VideoModel? _video;
  bool _isPlaying = true;
  bool _audioOnly = false;
  double _lastPosition = 0;
  double _duration = 0;

  VideoModel? get video => _video;
  YoutubePlayerController? get controller => _controller;
  bool get isActive => _video != null && _controller != null;
  bool get isPlaying => _isPlaying;
  bool get audioOnly => _audioOnly;
  double get lastPosition => _lastPosition;
  double get duration => _duration;
  double get progress =>
      _duration > 0 ? (_lastPosition / _duration).clamp(0.0, 1.0) : 0.0;

  void start(
    VideoModel video, {
    double startAt = 0,
    bool audioOnly = false,
  }) {
    if (_video?.id == video.id && _controller != null) {
      if (!_isPlaying) togglePlayPause();
      return;
    }

    _disposeControllerSync();

    _video = video;
    _audioOnly = audioOnly;
    _isPlaying = true;
    _lastPosition = startAt;
    _duration = 0;

    final newController = YoutubePlayerController.fromVideoId(
      videoId: video.id,
      autoPlay: true,
      startSeconds: startAt > 0 ? startAt : null,
      params: const YoutubePlayerParams(
        showControls: false,
        showFullscreenButton: false,
        enableCaption: false,
        playsInline: true,
        strictRelatedVideos: true,
        showVideoAnnotations: false,
      ),
    );

    _controller = newController;

    _stateSub = newController.stream.listen((value) {
      if (_controller != newController) return;
      final metaDuration = value.metaData.duration.inSeconds.toDouble();
      if (metaDuration > 0 && metaDuration != _duration) {
        _duration = metaDuration;
      }

      final state = value.playerState;
      if (state == PlayerState.cued || state == PlayerState.unStarted) {
        if (_isPlaying) {
          newController.playVideo();
        }
      } else if (state == PlayerState.playing) {
        if (!_isPlaying) {
          _isPlaying = true;
          notifyListeners();
        }
      } else if (state == PlayerState.paused) {
        if (_isPlaying) {
          _isPlaying = false;
          notifyListeners();
        }
      }
    });

    _progressTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      _pollProgress(newController);
    });

    notifyListeners();
  }

  Future<void> _pollProgress(YoutubePlayerController c) async {
    if (_controller != c || !_isPlaying) return;
    try {
      final pos = await c.currentTime.timeout(
        const Duration(milliseconds: 300),
        onTimeout: () => _lastPosition,
      );
      double dur = _duration;
      if (dur <= 0) {
        dur = await c.duration.timeout(
          const Duration(milliseconds: 300),
          onTimeout: () => _duration,
        );
      }
      if (_controller != c) return;
      if (pos != _lastPosition || dur != _duration) {
        _lastPosition = pos;
        _duration = dur;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> togglePlayPause() async {
    final c = _controller;
    if (c == null) return;
    if (_isPlaying) {
      _isPlaying = false;
      notifyListeners();
      try {
        await c.pauseVideo();
      } catch (_) {}
    } else {
      _isPlaying = true;
      notifyListeners();
      try {
        await c.playVideo();
      } catch (_) {}
    }
  }

  void setAudioOnly(bool value) {
    if (_audioOnly == value) return;
    _audioOnly = value;
    notifyListeners();
  }

  Future<double> getCurrentTime() async {
    final c = _controller;
    if (c == null) return _lastPosition;
    try {
      final t = await c.currentTime.timeout(
        const Duration(milliseconds: 350),
        onTimeout: () => _lastPosition,
      );
      _lastPosition = t;
      return t;
    } catch (_) {
      return _lastPosition;
    }
  }

  void _disposeControllerSync() {
    _progressTimer?.cancel();
    _progressTimer = null;
    final sub = _stateSub;
    _stateSub = null;
    final old = _controller;
    _controller = null;
    sub?.cancel();
    if (old != null) {
      old.close().catchError((_) {});
    }
  }

  Future<void> stop() async {
    _video = null;
    _isPlaying = false;
    _lastPosition = 0;
    _duration = 0;
    _progressTimer?.cancel();
    _progressTimer = null;
    final sub = _stateSub;
    _stateSub = null;
    final c = _controller;
    _controller = null;
    notifyListeners();

    try {
      await sub?.cancel();
    } catch (_) {}
    if (c != null) {
      try {
        await c.close().timeout(const Duration(milliseconds: 300));
      } catch (_) {}
    }
  }
}
