import 'package:material_ui/material_ui.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:mytube/models/video_model.dart';
import 'package:mytube/screens/shorts_screen.dart';
import 'package:mytube/theme/app_theme.dart';

class ShortsShelf extends StatelessWidget {
  final List<VideoModel> shorts;

  const ShortsShelf({
    super.key,
    required this.shorts,
  });

  @override
  Widget build(BuildContext context) {
    // If API hasn't loaded shorts yet, create sample shorts matching Image 2
    final displayShorts = shorts.isNotEmpty
        ? shorts
        : [
            VideoModel(
              id: 'shorts_soto_1',
              title: 'Senengnya nemu soto betawi enak di daerah P...',
              description: 'Kuliner soto betawi gurih',
              channelId: 'UCkuliner',
              channelTitle: 'Kuliner Viral',
              thumbnailUrl:
                  'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=500&fit=crop',
              publishedAt: DateTime.now(),
            ),
            VideoModel(
              id: 'shorts_bus_2',
              title: 'Bus Arab vs Indonesia: Mana yang Lebih Gahar?',
              description: 'Perbandingan bus arab dan indonesia',
              channelId: 'UCbus',
              channelTitle: 'Bus Mania',
              thumbnailUrl:
                  'https://images.unsplash.com/photo-1544620347-c4fd4a3d5957?w=500&fit=crop',
              publishedAt: DateTime.now(),
            ),
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Shorts header matching Image 2
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              // Red YouTube Shorts logo
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryRed,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Shorts',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.3,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.more_vert, color: Colors.grey, size: 20),
                onPressed: () {},
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ),

        // 2 Large vertical cards side by side matching Image 2
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _ShortCardLarge(
                  video: displayShorts[0],
                  titleOverride:
                      'Senengnya nemu soto betawi enak di daerah P...',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ShortsScreen(
                          initialShorts: displayShorts,
                          initialIndex: 0,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ShortCardLarge(
                  video: displayShorts.length > 1
                      ? displayShorts[1]
                      : displayShorts[0],
                  isNew: true,
                  bannerText: 'BUS ARAB\nVS\nINDONESIA',
                  titleOverride:
                      'Bus Arab vs Indonesia: Mana yang Lebih Gahar?',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ShortsScreen(
                          initialShorts: displayShorts,
                          initialIndex: 1,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }
}

class _ShortCardLarge extends StatelessWidget {
  final VideoModel video;
  final bool isNew;
  final String? bannerText;
  final String? titleOverride;
  final VoidCallback onTap;

  const _ShortCardLarge({
    required this.video,
    this.isNew = false,
    this.bannerText,
    this.titleOverride,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final titleText = titleOverride ?? video.title;

    return GestureDetector(
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: 9 / 14.5,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: AppTheme.darkCard,
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Thumbnail
              if (video.thumbnailUrl.isNotEmpty)
                CachedNetworkImage(
                  imageUrl: video.thumbnailUrl,
                  fit: BoxFit.cover,
                  placeholder: (_, __) =>
                      Container(color: Colors.grey.shade900),
                  errorWidget: (_, __, ___) =>
                      Container(color: Colors.grey.shade800),
                )
              else
                Container(color: Colors.grey.shade900),

              // Banner overlay text if any (e.g. BUS ARAB VS INDONESIA)
              if (bannerText != null)
                Positioned(
                  top: 36,
                  left: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      bannerText!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.amberAccent,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        shadows: [
                          Shadow(
                            blurRadius: 4,
                            color: Colors.black,
                            offset: Offset(1, 1),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // "Baru" badge on top-left if new
              if (isNew)
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'Baru',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

              // 3-dot menu at top-right
              Positioned(
                top: 4,
                right: 4,
                child: IconButton(
                  icon: const Icon(Icons.more_vert,
                      color: Colors.white, size: 18),
                  onPressed: () {},
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ),

              // Bottom gradient + video title
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.9),
                        Colors.black.withValues(alpha: 0.4),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: Text(
                    titleText,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
