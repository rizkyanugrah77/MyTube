import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:mytube/models/video_model.dart';
import 'package:mytube/models/comment_model.dart';
import 'package:mytube/providers/video_provider.dart';
import 'package:mytube/services/youtube_service.dart';
import 'package:mytube/theme/app_theme.dart';
import 'package:mytube/utils/format_utils.dart';

class ShortsScreen extends StatefulWidget {
  final List<VideoModel>? initialShorts;
  final int initialIndex;

  const ShortsScreen({
    super.key,
    this.initialShorts,
    this.initialIndex = 0,
  });

  @override
  State<ShortsScreen> createState() => _ShortsScreenState();
}

class _ShortsScreenState extends State<ShortsScreen> {
  late PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<VideoProvider>().fetchShorts();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<VideoProvider>(
      builder: (context, videoProvider, _) {
        final shorts = widget.initialShorts ?? videoProvider.shorts;

        if (videoProvider.isLoadingShorts && shorts.isEmpty) {
          return const Scaffold(
            backgroundColor: Colors.black,
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppTheme.primaryRed),
                  SizedBox(height: 16),
                  Text('Memuat YouTube Shorts...',
                      style: TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
            ),
          );
        }

        if (shorts.isEmpty) {
          return Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              title: const Text('Shorts', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.play_circle_outline, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text('Belum ada video Shorts',
                      style: TextStyle(color: Colors.white, fontSize: 16)),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => videoProvider.fetchShorts(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Muat Ulang'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryRed),
                  ),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              PageView.builder(
                controller: _pageController,
                scrollDirection: Axis.vertical,
                itemCount: shorts.length,
                onPageChanged: (index) {
                  setState(() => _currentIndex = index);
                },
                itemBuilder: (context, index) {
                  return _ShortItem(
                    video: shorts[index],
                    isActive: index == _currentIndex,
                  );
                },
              ),
              // Top Bar Overlay
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      if (Navigator.canPop(context))
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                      const Row(
                        children: [
                          Icon(Icons.bolt, color: AppTheme.primaryRed, size: 24),
                          SizedBox(width: 4),
                          Text(
                            'Shorts',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.search, color: Colors.white),
                        onPressed: () {},
                      ),
                      IconButton(
                        icon: const Icon(Icons.more_vert, color: Colors.white),
                        onPressed: () {},
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ShortItem extends StatefulWidget {
  final VideoModel video;
  final bool isActive;

  const _ShortItem({
    required this.video,
    required this.isActive,
  });

  @override
  State<_ShortItem> createState() => _ShortItemState();
}

class _ShortItemState extends State<_ShortItem> {
  YoutubePlayerController? _controller;
  bool _isLiked = false;
  bool _isDisliked = false;
  bool _isSubscribed = false;
  final YoutubeService _youtubeService = YoutubeService();

  @override
  void initState() {
    super.initState();
    if (widget.isActive) {
      _initPlayer();
    }
  }

  @override
  void didUpdateWidget(covariant _ShortItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      if (_controller == null) {
        _initPlayer();
      } else {
        _controller?.playVideo();
      }
    } else if (!widget.isActive && oldWidget.isActive) {
      _controller?.pauseVideo();
    }
  }

  void _initPlayer() {
    _controller = YoutubePlayerController.fromVideoId(
      videoId: widget.video.id,
      autoPlay: true,
      params: const YoutubePlayerParams(
        showControls: false,
        loop: true,
        mute: false,
        showFullscreenButton: false,
      ),
    );
  }

  @override
  void dispose() {
    _controller?.close();
    super.dispose();
  }

  void _showCommentsModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.darkSurface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.65,
          maxChildSize: 0.9,
          minChildSize: 0.4,
          expand: false,
          builder: (_, scrollCtrl) {
            return FutureBuilder<List<CommentModel>>(
              future: _youtubeService.fetchComments(widget.video.id),
              builder: (context, snapshot) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Text('Komentar Shorts',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.white)),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const Divider(color: Colors.white10),
                      if (snapshot.connectionState == ConnectionState.waiting)
                        const Expanded(
                          child: Center(
                            child: CircularProgressIndicator(color: AppTheme.primaryRed),
                          ),
                        )
                      else if (!snapshot.hasData || snapshot.data!.isEmpty)
                        const Expanded(
                          child: Center(
                            child: Text('Belum ada komentar untuk Shorts ini',
                                style: TextStyle(color: Colors.grey)),
                          ),
                        )
                      else
                        Expanded(
                          child: ListView.builder(
                            controller: scrollCtrl,
                            itemCount: snapshot.data!.length,
                            itemBuilder: (_, i) {
                              final comment = snapshot.data![i];
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CircleAvatar(
                                      radius: 16,
                                      backgroundImage: comment.authorAvatarUrl.isNotEmpty
                                          ? NetworkImage(comment.authorAvatarUrl)
                                          : null,
                                      child: comment.authorAvatarUrl.isEmpty
                                          ? const Icon(Icons.person, size: 16)
                                          : null,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(comment.authorName,
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.white70)),
                                          const SizedBox(height: 2),
                                          Text(comment.text,
                                              style: const TextStyle(
                                                  fontSize: 13, color: Colors.white)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Background Video / Player
        if (_controller != null && widget.isActive)
          Center(
            child: AspectRatio(
              aspectRatio: 9 / 16,
              child: YoutubePlayer(
                controller: _controller!,
              ),
            ),
          )
        else
          CachedNetworkImage(
            imageUrl: widget.video.thumbnailUrl,
            fit: BoxFit.cover,
            placeholder: (_, __) => Container(color: Colors.grey.shade900),
            errorWidget: (_, __, ___) => Container(color: Colors.black),
          ),

        // Gradient overlay for bottom readability
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 250,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.85),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),

        // Right Action Bar
        Positioned(
          right: 12,
          bottom: 80,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildActionButton(
                icon: _isLiked ? Icons.thumb_up : Icons.thumb_up_outlined,
                color: _isLiked ? Colors.white : Colors.white,
                label: FormatUtils.formatCount(widget.video.likeCount),
                onTap: () {
                  setState(() {
                    _isLiked = !_isLiked;
                    if (_isLiked) _isDisliked = false;
                  });
                },
              ),
              const SizedBox(height: 16),
              _buildActionButton(
                icon: _isDisliked ? Icons.thumb_down : Icons.thumb_down_outlined,
                color: Colors.white,
                label: 'Dislike',
                onTap: () {
                  setState(() {
                    _isDisliked = !_isDisliked;
                    if (_isDisliked) _isLiked = false;
                  });
                },
              ),
              const SizedBox(height: 16),
              _buildActionButton(
                icon: Icons.comment_outlined,
                color: Colors.white,
                label: FormatUtils.formatCount(widget.video.commentCount),
                onTap: () => _showCommentsModal(context),
              ),
              const SizedBox(height: 16),
              _buildActionButton(
                icon: Icons.share_outlined,
                color: Colors.white,
                label: 'Bagikan',
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Tautan disalin: https://youtube.com/shorts/${widget.video.id}'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              _buildActionButton(
                icon: Icons.repeat_rounded,
                color: Colors.white,
                label: 'Remix',
                onTap: () {},
              ),
              const SizedBox(height: 20),
              // Spinning sound disc icon
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white30, width: 2),
                  image: widget.video.thumbnailUrl.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(widget.video.thumbnailUrl),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
              ),
            ],
          ),
        ),

        // Bottom Left Info Area
        Positioned(
          left: 16,
          right: 90,
          bottom: 24,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Channel Row
              Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: Colors.grey.shade800,
                    backgroundImage: widget.video.channelAvatarUrl != null &&
                            widget.video.channelAvatarUrl!.isNotEmpty
                        ? NetworkImage(widget.video.channelAvatarUrl!)
                        : null,
                    child: widget.video.channelAvatarUrl == null ||
                            widget.video.channelAvatarUrl!.isEmpty
                        ? const Icon(Icons.person, size: 16, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.video.channelTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      setState(() => _isSubscribed = !_isSubscribed);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(_isSubscribed
                              ? 'Disubscribe ke ${widget.video.channelTitle}'
                              : 'Batal subscribe'),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _isSubscribed ? Colors.grey.shade800 : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        _isSubscribed ? 'Disubscribe' : 'Subscribe',
                        style: TextStyle(
                          color: _isSubscribed ? Colors.white : Colors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Video Title / Caption
              Text(
                widget.video.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  height: 1.3,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              // Audio / Sound track tag
              Row(
                children: [
                  const Icon(Icons.music_note, color: Colors.white, size: 13),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Suara asli - ${widget.video.channelTitle}',
                      style: const TextStyle(color: Colors.white70, fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}