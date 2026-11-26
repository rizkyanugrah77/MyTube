import 'package:material_ui/material_ui.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:mytube/models/channel_model.dart';
import 'package:mytube/models/video_model.dart';
import 'package:mytube/services/youtube_service.dart';
import 'package:mytube/widgets/video_card.dart';
import 'package:mytube/theme/app_theme.dart';
import 'package:mytube/utils/format_utils.dart';

class ChannelScreen extends StatefulWidget {
  final String channelId;
  const ChannelScreen({super.key, required this.channelId});

  @override
  State<ChannelScreen> createState() => _ChannelScreenState();
}

class _ChannelScreenState extends State<ChannelScreen> {
  final YoutubeService _youtubeService = YoutubeService();
  ChannelModel? _channel;
  List<VideoModel> _videos = [];
  bool _isLoading = true;
  bool _isSubscribed = false;

  @override
  void initState() {
    super.initState();
    _loadChannel();
  }

  Future<void> _loadChannel() async {
    try {
      final channel =
          await _youtubeService.fetchChannelDetails(widget.channelId);
      List<VideoModel> videos = [];
      if (channel.uploadsPlaylistId != null &&
          channel.uploadsPlaylistId!.isNotEmpty) {
        videos = await _youtubeService
            .fetchChannelVideos(channel.uploadsPlaylistId!);
      }
      if (mounted) {
        setState(() {
          _channel = channel;
          _videos = videos;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
            child: CircularProgressIndicator(color: AppTheme.primaryRed)),
      );
    }

    if (_channel == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Channel not found')),
      );
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 140,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: (_channel!.bannerUrl != null &&
                      _channel!.bannerUrl!.isNotEmpty)
                  ? CachedNetworkImage(
                      imageUrl: _channel!.bannerUrl!,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppTheme.primaryRed, Colors.black],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      ClipOval(
                        child: _channel!.thumbnailUrl.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: _channel!.thumbnailUrl,
                                width: 72,
                                height: 72,
                                fit: BoxFit.cover,
                                placeholder: (_, __) => Container(
                                  width: 72,
                                  height: 72,
                                  color: Colors.grey.shade800,
                                  alignment: Alignment.center,
                                  child: Text(
                                    _channel!.title.isNotEmpty
                                        ? _channel!.title[0]
                                        : 'C',
                                    style: const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white),
                                  ),
                                ),
                                errorWidget: (_, __, ___) => Container(
                                  width: 72,
                                  height: 72,
                                  color: Colors.grey.shade800,
                                  alignment: Alignment.center,
                                  child: Text(
                                    _channel!.title.isNotEmpty
                                        ? _channel!.title[0]
                                        : 'C',
                                    style: const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white),
                                  ),
                                ),
                              )
                            : Container(
                                width: 72,
                                height: 72,
                                color: Colors.grey.shade800,
                                alignment: Alignment.center,
                                child: Text(
                                  _channel!.title.isNotEmpty
                                      ? _channel!.title[0]
                                      : 'C',
                                  style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white),
                                ),
                              ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _channel!.title,
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${FormatUtils.formatCount(_channel!.subscriberCount)} subscribers • ${FormatUtils.formatCount(_channel!.videoCount)} videos',
                              style: TextStyle(
                                  color: Colors.grey.shade400, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() => _isSubscribed = !_isSubscribed);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isSubscribed
                            ? Colors.grey.shade800
                            : AppTheme.primaryRed,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20)),
                      ),
                      child: Text(_isSubscribed ? 'Subscribed' : 'Subscribe'),
                    ),
                  ),
                  if (_channel!.description.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      _channel!.description,
                      style:
                          TextStyle(color: Colors.grey.shade400, fontSize: 13),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 16),
                  const Divider(color: Colors.grey, height: 1),
                ],
              ),
            ),
          ),
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) => VideoCard(video: _videos[index]),
              childCount: _videos.length,
            ),
          ),
        ],
      ),
    );
  }
}
