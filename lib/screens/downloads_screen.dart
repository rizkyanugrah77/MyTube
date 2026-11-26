import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:mytube/models/video_model.dart';
import 'package:mytube/providers/library_provider.dart';
import 'package:mytube/screens/video_player_screen.dart';
import 'package:mytube/theme/app_theme.dart';
import 'package:mytube/utils/format_utils.dart';

class DownloadsScreen extends StatelessWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<LibraryProvider>(
      builder: (context, library, _) {
        return _VideoCollectionScaffold(
          title: 'Download',
          videos: library.downloads,
          emptyIcon: Icons.download_outlined,
          emptyText:
              'Belum ada video yang diunduh.\nTekan tombol Download di halaman video.',
          onRemove: (video) => library.removeDownload(video.id),
        );
      },
    );
  }
}

class SavedVideosScreen extends StatelessWidget {
  const SavedVideosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<LibraryProvider>(
      builder: (context, library, _) {
        return _VideoCollectionScaffold(
          title: 'Disimpan',
          videos: library.saved,
          emptyIcon: Icons.playlist_add,
          emptyText:
              'Belum ada video yang disimpan.\nTekan tombol Save di halaman video.',
          onRemove: (video) => library.removeSaved(video.id),
        );
      },
    );
  }
}

class _VideoCollectionScaffold extends StatelessWidget {
  final String title;
  final List<VideoModel> videos;
  final IconData emptyIcon;
  final String emptyText;
  final Future<void> Function(VideoModel video) onRemove;

  const _VideoCollectionScaffold({
    required this.title,
    required this.videos,
    required this.emptyIcon,
    required this.emptyText,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        backgroundColor: AppTheme.darkBg,
        foregroundColor: Colors.white,
        title: Text(title),
      ),
      body: videos.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(emptyIcon, size: 56, color: Colors.grey),
                    const SizedBox(height: 16),
                    Text(
                      emptyText,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: Colors.grey.shade400, fontSize: 13),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: videos.length,
              separatorBuilder: (_, __) =>
                  Divider(color: Colors.grey.shade900, height: 1),
              itemBuilder: (context, index) {
                final video = videos[index];
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 6),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => VideoPlayerScreen(video: video),
                      ),
                    );
                  },
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      width: 110,
                      height: 62,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          video.thumbnailUrl.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: video.thumbnailUrl,
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) =>
                                      Container(color: Colors.grey.shade900),
                                  errorWidget: (_, __, ___) =>
                                      Container(color: Colors.grey.shade800),
                                )
                              : Container(color: Colors.grey.shade900),
                          if (video.duration.isNotEmpty)
                            Positioned(
                              bottom: 4,
                              right: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: Text(
                                  FormatUtils.formatDuration(video.duration),
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  title: Text(
                    video.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      video.channelTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: Colors.grey.shade400, fontSize: 12),
                    ),
                  ),
                  trailing: IconButton(
                    tooltip: 'Hapus dari daftar',
                    icon: Icon(
                      title == 'Download'
                          ? Icons.download_done
                          : Icons.playlist_add_check,
                      color: AppTheme.primaryRed,
                    ),
                    onPressed: () => onRemove(video),
                  ),
                );
              },
            ),
    );
  }
}
