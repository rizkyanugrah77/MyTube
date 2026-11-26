import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:mytube/models/video_model.dart';
import 'package:mytube/providers/video_provider.dart';
import 'package:mytube/screens/video_player_screen.dart';
import 'package:mytube/screens/channel_screen.dart';
import 'package:mytube/utils/format_utils.dart';
import 'package:timeago/timeago.dart' as timeago;

class VideoCard extends StatelessWidget {
  final VideoModel video;
  const VideoCard({super.key, required this.video});

  @override
  Widget build(BuildContext context) {
    final avatar = video.channelAvatarUrl;

    return GestureDetector(
      onTap: () {
        context.read<VideoProvider>().closeMiniPlayer();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => VideoPlayerScreen(video: video),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail with duration badge
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: video.thumbnailUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: video.thumbnailUrl,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: Colors.grey.shade900,
                            child: const Center(
                              child: Icon(Icons.image,
                                  color: Colors.grey, size: 40),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.grey.shade900,
                            child: const Center(
                              child: Icon(Icons.videocam_outlined,
                                  color: Colors.grey, size: 40),
                            ),
                          ),
                        )
                      : Container(
                          color: Colors.grey.shade900,
                          child: const Center(
                            child: Icon(Icons.videocam_outlined,
                                color: Colors.grey, size: 40),
                          ),
                        ),
                ),

                // Duration badge on bottom right
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      video.duration.isNotEmpty
                          ? FormatUtils.formatDuration(video.duration)
                          : '12.42',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Video info row
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Channel avatar (Circle)
                  GestureDetector(
                    onTap: () {
                      if (video.channelId.isNotEmpty) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                ChannelScreen(channelId: video.channelId),
                          ),
                        );
                      }
                    },
                    child: ClipOval(
                      child: (avatar != null && avatar.isNotEmpty)
                          ? CachedNetworkImage(
                              imageUrl: avatar,
                              width: 36,
                              height: 36,
                              fit: BoxFit.cover,
                              placeholder: (_, __) =>
                                  _avatarPlaceholder(video.channelTitle),
                              errorWidget: (_, __, ___) =>
                                  _avatarPlaceholder(video.channelTitle),
                            )
                          : _avatarPlaceholder(video.channelTitle),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Title & Metadata
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          video.title,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                            height: 1.25,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${video.channelTitle} • ${FormatUtils.formatCount(video.viewCount)} x ditonton • ${timeago.format(video.publishedAt)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade400,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),

                  // 3-dot options menu
                  const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Icon(Icons.more_vert, color: Colors.grey, size: 20),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatarPlaceholder(String name) {
    return Container(
      width: 36,
      height: 36,
      decoration: const BoxDecoration(
        color: Colors.deepOrange,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : 'K',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
    );
  }
}
