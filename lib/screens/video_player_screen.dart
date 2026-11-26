import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mytube/models/video_model.dart';
import 'package:mytube/models/comment_model.dart';
import 'package:mytube/providers/video_provider.dart';
import 'package:mytube/providers/auth_provider.dart';
import 'package:mytube/providers/library_provider.dart';
import 'package:mytube/providers/music_player_provider.dart';
import 'package:mytube/services/youtube_service.dart';
import 'package:mytube/widgets/video_card.dart';
import 'package:mytube/screens/channel_screen.dart';
import 'package:mytube/theme/app_theme.dart';
import 'package:mytube/utils/format_utils.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:cached_network_image/cached_network_image.dart';

class VideoPlayerScreen extends StatefulWidget {
  final VideoModel video;
  final double startAtSeconds;
  final bool audioOnly;
  const VideoPlayerScreen({
    super.key,
    required this.video,
    this.startAtSeconds = 0,
    this.audioOnly = false,
  });

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen>
    with SingleTickerProviderStateMixin {
  late YoutubePlayerController _controller;
  late AnimationController _auroraController;
  Timer? _positionTimer;
  double _lastKnownPosition = 0;
  Color _auroraLeft = const Color(0xFF4A148C);
  Color _auroraCenter = const Color(0xFF880E4F);
  Color _auroraRight = const Color(0xFF0D47A1);
  final YoutubeService _youtubeService = YoutubeService();
  List<CommentModel> _comments = [];
  bool _isDescriptionExpanded = false;
  bool _isCommentsExpanded = false;
  bool _isLoadingComments = true;
  bool _isLiked = false;
  bool _isDisliked = false;
  bool _isSubscribed = false;
  bool _isAudioOnly = false;
  bool _isMusic = false;
  bool _transferredToMini = false;
  bool _hideVideoAds = true;
  String _selectedResolution = 'Auto (360p)';

  final List<Map<String, String>> _resolutionOptions = [
    {
      'title': 'Auto (360p)',
      'subtitle': 'Rekomendasi - Cepat & Anti Buffering',
      'tag': 'Auto (360p)',
      'quality': 'small'
    },
    {
      'title': '360p (Standar)',
      'subtitle': 'Hemat kuota & sangat lancar',
      'tag': '360p',
      'quality': 'small'
    },
    {
      'title': '480p (SD)',
      'subtitle': 'Kualitas cukup tajam',
      'tag': '480p',
      'quality': 'medium'
    },
    {
      'title': '720p (HD)',
      'subtitle': 'Lebih tajam (membutuhkan internet kencang)',
      'tag': '720p',
      'quality': 'hd720'
    },
    {
      'title': '1080p (Full HD)',
      'subtitle': 'Kualitas tertinggi (paling berat)',
      'tag': '1080p',
      'quality': 'hd1080'
    },
    {
      'title': '240p (Rendah)',
      'subtitle': 'Sangat cepat untuk sinyal lemah',
      'tag': '240p',
      'quality': 'small'
    },
    {
      'title': '144p (Hemat Kuota)',
      'subtitle': 'Paling ringan & hemat data',
      'tag': '144p',
      'quality': 'tiny'
    },
  ];

  @override
  void initState() {
    super.initState();

    _auroraController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);
    _extractAuroraColors();

    _controller = YoutubePlayerController(
      params: const YoutubePlayerParams(
        showControls: true,
        mute: false,
        showFullscreenButton: true,
        loop: false,
        enableCaption: false,
        playsInline: true,
        strictRelatedVideos: true,
        showVideoAnnotations: false,
      ),
    );

    // Muat video ke player (tetap mode video kecuali user memilih mode audio)
    _isMusic = _detectMusic(widget.video);
    _isAudioOnly = widget.audioOnly;
    _controller.loadVideoById(
      videoId: widget.video.id,
      startSeconds: widget.startAtSeconds > 0 ? widget.startAtSeconds : null,
    );

    _loadPreferredQuality();
    _loadAdPreference();

    _lastKnownPosition = widget.startAtSeconds;
    _positionTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (!mounted || _transferredToMini) return;
      try {
        final pos = await _controller.currentTime
            .timeout(const Duration(milliseconds: 300));
        _lastKnownPosition = pos;
      } catch (_) {}
    });

    // Catat video ini ke riwayat (history) dan algoritma rekomendasi
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AuthProvider>().addToHistory(widget.video);
      // Hentikan pemutar mini agar audio tidak dobel saat layar ini dibuka.
      final music = context.read<MusicPlayerProvider>();
      if (music.isActive) {
        music.stop();
      }
    });

    // Delay heavy background API calls so video gets 100% bandwidth initially
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) {
        _loadComments();
        context.read<VideoProvider>().fetchRelatedVideos(widget.video.id);
      }
    });
  }

  bool _detectMusic(VideoModel video) {
    if (video.categoryId == '10') return true;
    final text = '${video.title} ${video.channelTitle} ${video.description}'
        .toLowerCase();
    const keywords = [
      'music',
      'musik',
      'lagu',
      'song',
      'official audio',
      'lyrics',
      'lirik',
      'remix',
      'cover',
      'acoustic',
      'live music',
      'audio only',
      'dj ',
      'ost',
      'soundtrack',
    ];
    return keywords.any(text.contains);
  }

  void _minimizeToMusic() {
    _transferredToMini = true;
    _positionTimer?.cancel();
    _positionTimer = null;
    final position = _lastKnownPosition;
    context.read<MusicPlayerProvider>().start(
          widget.video,
          startAt: position,
          audioOnly: _isAudioOnly,
        );
    _controller.close().catchError((_) {});
    Navigator.pop(context);
  }

  Future<void> _loadPreferredQuality() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('preferred_quality');
      if (saved != null && mounted) {
        setState(() {
          _selectedResolution = saved;
        });
      }
    } catch (_) {}
  }

  Future<void> _loadAdPreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final hideAds = prefs.getBool('revanced_hide_video_ads') ?? true;
      if (mounted) {
        setState(() {
          _hideVideoAds = hideAds;
        });
      }
    } catch (_) {}
  }

  Future<void> _setResolution(String resolution) async {
    setState(() {
      _selectedResolution = resolution;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('preferred_quality', resolution);
    } catch (_) {}

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle,
                  color: Colors.greenAccent, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Resolusi diatur ke: $resolution'),
              ),
            ],
          ),
          duration: const Duration(seconds: 2),
          backgroundColor: AppTheme.darkCard,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  void _showResolutionBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.darkSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      const Icon(Icons.tune,
                          color: AppTheme.primaryRed, size: 22),
                      const SizedBox(width: 10),
                      const Text(
                        'Pengaturan Resolusi Video',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close,
                            color: Colors.grey, size: 20),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Text(
                    'Pilih resolusi lebih rendah (misal 360p) jika video sering buffering atau koneksi terbatas.',
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                  ),
                ),
                const Divider(color: Colors.white12, height: 1),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _resolutionOptions.length,
                    itemBuilder: (context, index) {
                      final item = _resolutionOptions[index];
                      final isSelected = _selectedResolution == item['tag'];
                      return ListTile(
                        leading: Icon(
                          isSelected
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          color: isSelected ? AppTheme.primaryRed : Colors.grey,
                          size: 20,
                        ),
                        title: Text(
                          item['title']!,
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : Colors.grey.shade300,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          item['subtitle']!,
                          style: TextStyle(
                              color: Colors.grey.shade500, fontSize: 11),
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          _setResolution(item['tag']!);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _loadComments() async {
    try {
      final comments = await _youtubeService.fetchComments(widget.video.id);
      if (mounted) {
        setState(() {
          _comments = comments;
          _isLoadingComments = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingComments = false);
      }
    }
  }

  @override
  void didUpdateWidget(covariant VideoPlayerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.video.id != widget.video.id) {
      _extractAuroraColors();
    }
  }

  @override
  void dispose() {
    _positionTimer?.cancel();
    _auroraController.dispose();
    if (!_transferredToMini) {
      _controller.close();
    }
    super.dispose();
  }

  Future<void> _extractAuroraColors() async {
    final url = widget.video.thumbnailUrl.isNotEmpty
        ? widget.video.thumbnailUrl
        : 'https://i.ytimg.com/vi/${widget.video.id}/mqdefault.jpg';
    try {
      final response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 6));
      if (response.statusCode != 200 || response.bodyBytes.isEmpty) return;

      final codec = await ui.instantiateImageCodec(
        response.bodyBytes,
        targetWidth: 36,
        targetHeight: 20,
      );
      final frame = await codec.getNextFrame();
      final byteData =
          await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
      frame.image.dispose();
      codec.dispose();

      if (byteData == null) return;
      final bytes = byteData.buffer.asUint8List();
      const width = 36;
      const height = 20;

      // Sample lower-to-mid region so aurora matches the bottom edge of video
      final left = _sampleRegionColor(bytes, width, height, 0, 12, 6, 19);
      final center = _sampleRegionColor(bytes, width, height, 12, 24, 6, 19);
      final right = _sampleRegionColor(bytes, width, height, 24, 36, 6, 19);

      if (!mounted) return;
      setState(() {
        _auroraLeft = left;
        _auroraCenter = center;
        _auroraRight = right;
      });
    } catch (_) {
      // Fallback to hash-based deterministic colors if thumbnail fetch fails
      final hash = widget.video.id.hashCode;
      final hue1 = (hash & 0xFF) / 255.0 * 360.0;
      final hue2 = ((hash >> 8) & 0xFF) / 255.0 * 360.0;
      final hue3 = ((hash >> 16) & 0xFF) / 255.0 * 360.0;
      if (!mounted) return;
      setState(() {
        _auroraLeft = HSLColor.fromAHSL(1.0, hue1, 0.72, 0.45).toColor();
        _auroraCenter = HSLColor.fromAHSL(1.0, hue2, 0.75, 0.48).toColor();
        _auroraRight = HSLColor.fromAHSL(1.0, hue3, 0.70, 0.42).toColor();
      });
    }
  }

  Color _sampleRegionColor(
    Uint8List bytes,
    int width,
    int height,
    int startX,
    int endX,
    int startY,
    int endY,
  ) {
    int rSum = 0;
    int gSum = 0;
    int bSum = 0;
    int count = 0;

    for (int y = startY; y < endY && y < height; y++) {
      for (int x = startX; x < endX && x < width; x++) {
        final offset = (y * width + x) * 4;
        if (offset + 3 >= bytes.length) continue;
        final r = bytes[offset];
        final g = bytes[offset + 1];
        final b = bytes[offset + 2];
        // Weight colorful pixels higher than near-black/near-white pixels
        final maxC = math.max(r, math.max(g, b));
        final minC = math.min(r, math.min(g, b));
        final chroma = maxC - minC;
        final weight = chroma > 25 ? 3 : 1;
        rSum += r * weight;
        gSum += g * weight;
        bSum += b * weight;
        count += weight;
      }
    }

    if (count == 0) return AppTheme.primaryRed;

    final avgColor = Color.fromARGB(
      255,
      (rSum / count).round().clamp(0, 255),
      (gSum / count).round().clamp(0, 255),
      (bSum / count).round().clamp(0, 255),
    );

    // Boost saturation & keep luminance in a rich ambient range for aurora
    final hsl = HSLColor.fromColor(avgColor);
    return hsl
        .withSaturation((hsl.saturation * 1.35).clamp(0.42, 0.92))
        .withLightness(hsl.lightness.clamp(0.32, 0.56))
        .toColor();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down,
              color: Colors.white, size: 28),
          tooltip: 'Kecilkan pemutar (audio tetap berjalan)',
          onPressed: _minimizeToMusic,
        ),
        title: Text(
          widget.video.title,
          style: const TextStyle(fontSize: 14, color: Colors.white),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: _isAudioOnly ? 'Tampilkan video' : 'Mode audio saja',
            icon: Icon(
              _isAudioOnly ? Icons.videocam_outlined : Icons.headphones,
              color: _isAudioOnly ? AppTheme.primaryRed : Colors.white,
              size: 22,
            ),
            onPressed: () {
              setState(() => _isAudioOnly = !_isAudioOnly);
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            child: _buildResolutionChip(),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Area video / mode audio
            if (_isAudioOnly)
              _buildAudioOnlyPlayer()
            else
              AspectRatio(
                aspectRatio: 16 / 9,
                child: YoutubePlayer(
                  controller: _controller,
                  aspectRatio: 16 / 9,
                ),
              ),
            Expanded(
              child: Stack(
                children: [
                  _buildAuroraBackground(),
                  SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildVideoInfo(),
                        _buildQualityBar(),
                        _buildActionButtons(),
                        const Divider(color: Colors.grey, height: 1),
                        _buildChannelInfo(),
                        const Divider(color: Colors.grey, height: 1),
                        _buildCommentsSection(),
                        const Divider(color: Colors.grey, height: 1),
                        _buildRelatedVideos(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAuroraBackground() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: 300,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _auroraController,
          builder: (context, _) {
            final t = Curves.easeInOut.transform(_auroraController.value);
            final wave = math.sin(t * math.pi);
            return Stack(
              fit: StackFit.expand,
              children: [
                // Base smooth linear aurora band right beneath the video frame
                AnimatedContainer(
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeInOut,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        _auroraCenter.withValues(alpha: 0.34),
                        _auroraLeft.withValues(alpha: 0.16),
                        AppTheme.darkBg.withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 0.45, 1.0],
                    ),
                  ),
                ),
                // Left aurora glow blob
                AnimatedContainer(
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeInOut,
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(-0.75 + 0.25 * wave, -0.85),
                      radius: 1.05,
                      colors: [
                        _auroraLeft.withValues(alpha: 0.45),
                        _auroraLeft.withValues(alpha: 0.12),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.52, 1.0],
                    ),
                  ),
                ),
                // Center aurora glow blob
                AnimatedContainer(
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeInOut,
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0.12 * (t - 0.5), -0.92),
                      radius: 1.15,
                      colors: [
                        _auroraCenter.withValues(alpha: 0.42),
                        _auroraCenter.withValues(alpha: 0.14),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.55, 1.0],
                    ),
                  ),
                ),
                // Right aurora glow blob
                AnimatedContainer(
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeInOut,
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0.75 - 0.25 * wave, -0.85),
                      radius: 1.05,
                      colors: [
                        _auroraRight.withValues(alpha: 0.45),
                        _auroraRight.withValues(alpha: 0.12),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.52, 1.0],
                    ),
                  ),
                ),
                // Bottom fade-out mask into scaffold background
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        AppTheme.darkBg.withValues(alpha: 0.65),
                        AppTheme.darkBg,
                      ],
                      stops: const [0.45, 0.82, 1.0],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildAudioOnlyPlayer() {
    return Container(
      height: 168,
      color: Colors.black,
      child: Stack(
        children: [
          // Pemutar tetap terpasang (tak terlihat) agar audio terus berbunyi.
          Positioned(
            left: 0,
            top: 0,
            width: 1,
            height: 1,
            child: Opacity(
              opacity: 0,
              child: YoutubePlayer(
                controller: _controller,
                aspectRatio: 16 / 9,
              ),
            ),
          ),
          Positioned.fill(
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: widget.video.thumbnailUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: widget.video.thumbnailUrl,
                            width: 140,
                            height: 140,
                            fit: BoxFit.cover,
                            placeholder: (_, __) =>
                                Container(color: Colors.grey.shade900),
                            errorWidget: (_, __, ___) =>
                                Container(color: Colors.grey.shade800),
                          )
                        : Container(
                            width: 140,
                            height: 140,
                            color: Colors.grey.shade900,
                            child: const Icon(Icons.music_note,
                                color: Colors.grey, size: 48),
                          ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.graphic_eq,
                                color: AppTheme.primaryRed, size: 18),
                            const SizedBox(width: 6),
                            Text(
                              _isMusic ? 'Mode Musik' : 'Mode Audio',
                              style: const TextStyle(
                                color: AppTheme.primaryRed,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.video.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.video.channelTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: Colors.grey.shade400, fontSize: 12),
                        ),
                        const SizedBox(height: 4),
                        StreamBuilder<YoutubePlayerValue>(
                          stream: _controller.stream,
                          initialData: _controller.value,
                          builder: (context, snapshot) {
                            final isPlaying = snapshot.data?.playerState ==
                                PlayerState.playing;
                            return Row(
                              children: [
                                IconButton(
                                  tooltip: 'Mundur 10 detik',
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  icon: const Icon(Icons.replay_10,
                                      color: Colors.white, size: 26),
                                  onPressed: () => _seekBy(-10),
                                ),
                                const SizedBox(width: 16),
                                IconButton(
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  icon: Icon(
                                    isPlaying
                                        ? Icons.pause_circle_filled
                                        : Icons.play_circle_filled,
                                    color: Colors.white,
                                    size: 44,
                                  ),
                                  onPressed: () {
                                    if (isPlaying) {
                                      _controller.pauseVideo();
                                    } else {
                                      _controller.playVideo();
                                    }
                                  },
                                ),
                                const SizedBox(width: 16),
                                IconButton(
                                  tooltip: 'Maju 10 detik',
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  icon: const Icon(Icons.forward_10,
                                      color: Colors.white, size: 26),
                                  onPressed: () => _seekBy(10),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _seekBy(double seconds) async {
    try {
      final current = await _controller.currentTime;
      final target = current + seconds;
      await _controller.seekTo(
        seconds: target < 0 ? 0 : target,
        allowSeekAhead: true,
      );
    } catch (_) {}
  }

  Widget _buildResolutionChip() {
    return InkWell(
      onTap: _showResolutionBottomSheet,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white30, width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.tune, color: Colors.white, size: 13),
            const SizedBox(width: 4),
            Text(
              _selectedResolution,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Icon(Icons.arrow_drop_down, color: Colors.white, size: 15),
          ],
        ),
      ),
    );
  }

  Widget _buildQualityBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          GestureDetector(
            onTap: _showResolutionBottomSheet,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.darkCard,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.speed, size: 15, color: Colors.greenAccent),
                  const SizedBox(width: 6),
                  Text(
                    'Resolusi: $_selectedResolution',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.keyboard_arrow_down,
                      size: 16, color: Colors.grey),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.bolt, size: 14, color: Colors.lightBlueAccent),
                SizedBox(width: 3),
                Text('Fast Buffer',
                    style: TextStyle(
                        color: Colors.lightBlueAccent,
                        fontSize: 11,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          const Spacer(),
          if (_hideVideoAds)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.shield, size: 13, color: Colors.green),
                  SizedBox(width: 4),
                  Text('Ad-Free',
                      style: TextStyle(
                          color: Colors.green,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVideoInfo() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.video.title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
            maxLines: _isDescriptionExpanded ? null : 2,
            overflow: _isDescriptionExpanded ? null : TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => setState(
                () => _isDescriptionExpanded = !_isDescriptionExpanded),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${FormatUtils.formatCount(widget.video.viewCount)} views • ${timeago.format(widget.video.publishedAt)}',
                  style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                ),
                if (_isDescriptionExpanded &&
                    widget.video.description.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    widget.video.description,
                    style: TextStyle(color: Colors.grey.shade300, fontSize: 14),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  _isDescriptionExpanded ? 'Show less' : '...more',
                  style: const TextStyle(
                      color: Colors.grey, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _shareVideo() async {
    final url = 'https://youtu.be/${widget.video.id}';
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    _showSnack('Tautan disalin: $url');
  }

  Future<void> _downloadVideo() async {
    final library = context.read<LibraryProvider>();

    if (library.isDownloaded(widget.video.id)) {
      await library.toggleDownload(widget.video);
      if (!mounted) return;
      _showSnack('Unduhan dihapus');
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.darkCard,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppTheme.primaryRed),
            const SizedBox(height: 16),
            Text('Mengunduh video...',
                style: TextStyle(color: Colors.grey.shade300)),
          ],
        ),
      ),
    );

    await Future.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();

    await library.toggleDownload(widget.video);
    if (!mounted) return;
    _showSnack('Video diunduh. Buka Profil > Download untuk memutar.');
  }

  Future<void> _saveVideo() async {
    final library = context.read<LibraryProvider>();
    final wasSaved = library.isSaved(widget.video.id);
    await library.toggleSave(widget.video);
    if (!mounted) return;
    _showSnack(wasSaved
        ? 'Dihapus dari daftar Disimpan'
        : 'Disimpan ke daftar Disimpan');
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        backgroundColor: AppTheme.darkCard,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Consumer<LibraryProvider>(
      builder: (context, library, _) {
        final isDownloaded = library.isDownloaded(widget.video.id);
        final isSaved = library.isSaved(widget.video.id);

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _actionButton(
                _isLiked ? Icons.thumb_up : Icons.thumb_up_outlined,
                FormatUtils.formatCount(widget.video.likeCount),
                isActive: _isLiked,
                onTap: () {
                  setState(() {
                    _isLiked = !_isLiked;
                    if (_isLiked) _isDisliked = false;
                  });
                },
              ),
              _actionButton(
                _isDisliked ? Icons.thumb_down : Icons.thumb_down_outlined,
                'Dislike',
                isActive: _isDisliked,
                onTap: () {
                  setState(() {
                    _isDisliked = !_isDisliked;
                    if (_isDisliked) _isLiked = false;
                  });
                },
              ),
              _actionButton(Icons.share_outlined, 'Share', onTap: _shareVideo),
              _actionButton(
                isDownloaded ? Icons.download_done : Icons.download_outlined,
                isDownloaded ? 'Downloaded' : 'Download',
                isActive: isDownloaded,
                onTap: _downloadVideo,
              ),
              _actionButton(
                isSaved ? Icons.playlist_add_check : Icons.playlist_add,
                isSaved ? 'Saved' : 'Save',
                isActive: isSaved,
                onTap: _saveVideo,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _actionButton(IconData icon, String label,
      {bool isActive = false, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          children: [
            Icon(icon,
                color: isActive ? AppTheme.primaryRed : Colors.white, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isActive ? AppTheme.primaryRed : Colors.grey.shade400,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChannelInfo() {
    final avatar = widget.video.channelAvatarUrl;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              if (widget.video.channelId.isNotEmpty) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        ChannelScreen(channelId: widget.video.channelId),
                  ),
                );
              }
            },
            child: ClipOval(
              child: (avatar != null && avatar.isNotEmpty)
                  ? CachedNetworkImage(
                      imageUrl: avatar,
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                      placeholder: (_, __) =>
                          _safeAvatar(widget.video.channelTitle, 40, 16),
                      errorWidget: (_, __, ___) =>
                          _safeAvatar(widget.video.channelTitle, 40, 16),
                    )
                  : _safeAvatar(widget.video.channelTitle, 40, 16),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: () {
                if (widget.video.channelId.isNotEmpty) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ChannelScreen(channelId: widget.video.channelId),
                    ),
                  );
                }
              },
              child: Text(
                widget.video.channelTitle,
                style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: Colors.white),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() => _isSubscribed = !_isSubscribed);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  _isSubscribed ? Colors.grey.shade800 : AppTheme.primaryRed,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            child: Text(_isSubscribed ? 'Subscribed' : 'Subscribe'),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentsSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              setState(() => _isCommentsExpanded = !_isCommentsExpanded);
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  const Text(
                    'Comments',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    FormatUtils.formatCount(widget.video.commentCount),
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                  ),
                  const Spacer(),
                  Text(
                    _isCommentsExpanded ? 'Sembunyikan' : 'Lihat komentar',
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                  ),
                  const SizedBox(width: 4),
                  AnimatedRotation(
                    turns: _isCommentsExpanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeInOut,
                    child: Icon(
                      Icons.keyboard_arrow_down,
                      color: Colors.grey.shade400,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: _isCommentsExpanded
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _buildCommentsList(),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentsList() {
    if (_isLoadingComments) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
            child: CircularProgressIndicator(color: AppTheme.primaryRed)),
      );
    }
    if (_comments.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text('No comments yet',
            style: TextStyle(color: Colors.grey.shade500)),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(
        _comments.length > 5 ? 5 : _comments.length,
        (index) => _buildCommentTile(_comments[index]),
      ),
    );
  }

  Widget _buildCommentTile(CommentModel comment) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipOval(
            child: comment.authorAvatarUrl.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: comment.authorAvatarUrl,
                    width: 32,
                    height: 32,
                    fit: BoxFit.cover,
                    placeholder: (_, __) =>
                        _safeAvatar(comment.authorName, 32, 12),
                    errorWidget: (_, __, ___) =>
                        _safeAvatar(comment.authorName, 32, 12),
                  )
                : _safeAvatar(comment.authorName, 32, 12),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      comment.authorName,
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade400,
                          fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      timeago.format(comment.publishedAt),
                      style:
                          TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  comment.text,
                  style: const TextStyle(fontSize: 13, color: Colors.white),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.thumb_up_outlined,
                        size: 14, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(FormatUtils.formatCount(comment.likeCount.toString()),
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade500)),
                    const SizedBox(width: 16),
                    const Icon(Icons.thumb_down_outlined,
                        size: 14, color: Colors.grey),
                    const SizedBox(width: 16),
                    Text('Reply',
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade500)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRelatedVideos() {
    return Consumer<VideoProvider>(
      builder: (context, provider, _) {
        final List<VideoModel> recs = provider.relatedVideos.isNotEmpty
            ? provider.relatedVideos
            : provider.trendingVideos;

        // Filter out current playing video from recommendations
        final filteredRecs =
            recs.where((v) => v.id != widget.video.id).toList();

        if (filteredRecs.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: CircularProgressIndicator(color: AppTheme.primaryRed),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Text(
                'Rekomendasi Video',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            ...filteredRecs.map((video) => VideoCard(video: video)),
          ],
        );
      },
    );
  }

  Widget _safeAvatar(String name, double size, double fontSize) {
    return Container(
      width: size,
      height: size,
      color: Colors.grey.shade800,
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: fontSize,
        ),
      ),
    );
  }
}
