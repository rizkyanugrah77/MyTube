import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import 'package:mytube/providers/video_provider.dart';
import 'package:mytube/providers/auth_provider.dart';
import 'package:mytube/providers/music_player_provider.dart';
import 'package:mytube/screens/search_screen.dart';
import 'package:mytube/screens/library_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:mytube/screens/video_player_screen.dart';
import 'package:mytube/widgets/video_card.dart';
import 'package:mytube/widgets/shorts_shelf.dart';
import 'package:mytube/widgets/shimmer_loading.dart';
import 'package:mytube/theme/app_theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  int _currentIndex = 0;
  int _lastHistoryLength = -1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      final videoProvider = context.read<VideoProvider>();
      if (auth.isSignedIn) {
        videoProvider.syncHomeFeedWithGoogleAccount(
          isSignedIn: true,
          name: auth.displayName,
          email: auth.email,
          watchHistory: auth.watchHistory,
          accessToken: auth.accessToken,
        );
      } else {
        videoProvider.fetchTrendingVideos();
        videoProvider.fetchShorts();
      }
    });
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300) {
      context.read<VideoProvider>().loadMoreTrending();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Widget _getBody() {
    switch (_currentIndex) {
      case 0:
        return _buildHome();
      case 1:
        return _buildSubscriptionTab();
      case 2:
        return _buildNotificationTab();
      case 3:
      default:
        return const LibraryScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: _getBody()),
            _buildMiniPlayer(),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppTheme.darkBg,
          border: Border(
            top: BorderSide(color: Colors.grey.shade900, width: 0.5),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppTheme.darkBg,
          selectedItemColor: Colors.white,
          unselectedItemColor: Colors.white,
          selectedFontSize: 10,
          unselectedFontSize: 10,
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_filled),
              label: 'Beranda',
            ),
            BottomNavigationBarItem(
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.subscriptions_outlined),
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppTheme.primaryRed,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
              activeIcon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.subscriptions),
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppTheme.primaryRed,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
              label: 'Subscription',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.notifications_outlined),
              activeIcon: Icon(Icons.notifications),
              label: 'Notifikasi',
            ),
            BottomNavigationBarItem(
              icon: Consumer<AuthProvider>(
                builder: (context, auth, _) {
                  if (auth.isSignedIn &&
                      auth.photoUrl != null &&
                      auth.photoUrl!.isNotEmpty) {
                    return Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _currentIndex == 3
                              ? Colors.white
                              : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: ClipOval(
                        child: CachedNetworkImage(
                          imageUrl: auth.photoUrl!,
                          width: 24,
                          height: 24,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => const CircleAvatar(
                            radius: 12,
                            backgroundColor: Colors.grey,
                            child: Icon(Icons.person,
                                size: 14, color: Colors.white),
                          ),
                          errorWidget: (_, __, ___) => const CircleAvatar(
                            radius: 12,
                            backgroundColor: Colors.grey,
                            child: Icon(Icons.person,
                                size: 14, color: Colors.white),
                          ),
                        ),
                      ),
                    );
                  }
                  // Belum login: tampilkan ikon akun standar YouTube
                  return const Icon(Icons.account_circle_outlined);
                },
              ),
              activeIcon: Consumer<AuthProvider>(
                builder: (context, auth, _) {
                  if (auth.isSignedIn &&
                      auth.photoUrl != null &&
                      auth.photoUrl!.isNotEmpty) {
                    return Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: ClipOval(
                        child: CachedNetworkImage(
                          imageUrl: auth.photoUrl!,
                          width: 24,
                          height: 24,
                          fit: BoxFit.cover,
                        ),
                      ),
                    );
                  }
                  return const Icon(Icons.account_circle);
                },
              ),
              label: 'Anda',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHome() {
    return Consumer2<AuthProvider, VideoProvider>(
      builder: (context, auth, videoProvider, _) {
        if (auth.isSignedIn && auth.watchHistory.length != _lastHistoryLength) {
          _lastHistoryLength = auth.watchHistory.length;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            videoProvider.syncHomeFeedWithGoogleAccount(
              isSignedIn: true,
              name: auth.displayName,
              email: auth.email,
              watchHistory: auth.watchHistory,
              accessToken: auth.accessToken,
            );
          });
        }

        return Column(
          children: [
            _buildAppBar(),
            _buildCategoryChips(),
            Expanded(child: _buildVideoList(auth)),
          ],
        );
      },
    );
  }

  Widget _buildSubscriptionTab() {
    return Column(
      children: [
        _buildAppBar(),
        const Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.subscriptions_outlined,
                    size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'Subscription',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Video dari channel yang kamu subscribe\nakan muncul di sini',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationTab() {
    return Column(
      children: [
        _buildAppBar(),
        const Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.notifications_outlined,
                    size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'Notifikasi',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Notifikasi dari channel favoritmu\nakan muncul di sini',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // App Bar matching Image 2 exactly:
  // Left: AyoTube Red Logo + "AyoTube" text
  // Right: Video camera icon + Search icon
  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // AyoTube red logo
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: AppTheme.primaryRed,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(
              Icons.play_arrow_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 4),
          const Text(
            'AyoTube',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.8,
              color: Colors.white,
            ),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.videocam_outlined,
                size: 26, color: Colors.white),
            onPressed: () {},
            padding: const EdgeInsets.all(6),
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.search, size: 24, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SearchScreen()),
              );
            },
            padding: const EdgeInsets.all(6),
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  // Category chips matching Image 2:
  // First item: Compass Explore icon inside rounded square
  // Followed by: Semua, Diviralkan, Game, Podcast, etc.
  Widget _buildCategoryChips() {
    return Consumer<VideoProvider>(
      builder: (context, provider, _) {
        final List<String> categories = [
          'Semua',
          'Diviralkan',
          'Game',
          'Podcast',
          'Musik',
          'Berita',
          'Olahraga',
          'Film',
        ];

        return Container(
          height: 36,
          margin: const EdgeInsets.only(bottom: 6),
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              // Compass Explore button
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: AppTheme.darkCard,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Center(
                  child: Icon(Icons.explore_outlined,
                      color: Colors.white, size: 20),
                ),
              ),

              // Categories
              ...categories.map((cat) {
                final isSelected = cat == 'Semua' &&
                        (provider.selectedCategory == 'All' ||
                            provider.selectedCategory == 'Semua') ||
                    cat == provider.selectedCategory;

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () {
                      provider.setCategory(cat == 'Semua' ? 'All' : cat);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.white : AppTheme.darkCard,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          cat,
                          style: TextStyle(
                            color: isSelected ? Colors.black : Colors.white,
                            fontSize: 13,
                            fontWeight:
                                isSelected ? FontWeight.bold : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  // Video List with Shorts shelf at the top matching Image 2
  Widget _buildVideoList(AuthProvider auth) {
    return Consumer<VideoProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const ShimmerLoading();
        }

        if (provider.error.isNotEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.info_outline, size: 48, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text(
                    'Gagal memuat video',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    provider.error,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      final category = provider.selectedCategory;
                      if (category != 'All' && category != 'Semua') {
                        provider.fetchCategoryVideos(category);
                      } else if (auth.isSignedIn) {
                        provider.syncHomeFeedWithGoogleAccount(
                          isSignedIn: true,
                          name: auth.displayName,
                          email: auth.email,
                          watchHistory: auth.watchHistory,
                        );
                      } else {
                        provider.fetchTrendingVideos();
                      }
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Coba Lagi'),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryRed),
                  ),
                ],
              ),
            ),
          );
        }

        final videos = provider.selectedCategory == 'All' ||
                provider.selectedCategory == 'Semua'
            ? provider.trendingVideos
            : (provider.searchResults.isNotEmpty
                ? provider.searchResults
                : provider.trendingVideos);

        // Shorts shelf di atas feed video
        final bool showShorts = provider.selectedCategory == 'All' ||
            provider.selectedCategory == 'Semua';

        final int totalItemCount = videos.length +
            (showShorts ? 1 : 0) +
            (provider.isLoadingMore ? 1 : 0);

        return RefreshIndicator(
          onRefresh: () async {
            final category = provider.selectedCategory;
            if (category != 'All' && category != 'Semua') {
              await provider.fetchCategoryVideos(category);
            } else if (auth.isSignedIn) {
              await provider.syncHomeFeedWithGoogleAccount(
                isSignedIn: true,
                name: auth.displayName,
                email: auth.email,
                watchHistory: auth.watchHistory,
                accessToken: auth.accessToken,
                forceRefresh: true,
              );
            } else {
              await provider.fetchTrendingVideos();
              await provider.fetchShorts();
            }
          },
          color: AppTheme.primaryRed,
          child: ListView.builder(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: totalItemCount,
            itemBuilder: (context, index) {
              // Shorts shelf di paling atas sebelum video feed matching Image 2
              if (showShorts && index == 0) {
                return ShortsShelf(shorts: provider.shorts);
              }

              final int lastIndex = totalItemCount - 1;
              if (provider.isLoadingMore && index == lastIndex) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child:
                        CircularProgressIndicator(color: AppTheme.primaryRed),
                  ),
                );
              }

              final int videoIndex = showShorts ? index - 1 : index;

              if (videoIndex >= 0 && videoIndex < videos.length) {
                return VideoCard(video: videos[videoIndex]);
              }

              return const SizedBox.shrink();
            },
          ),
        );
      },
    );
  }

  // Mini-player docked di atas bottom navigation bar
  Widget _buildMiniPlayer() {
    return Consumer<MusicPlayerProvider>(
      builder: (context, music, _) {
        final video = music.video;
        if (!music.isActive || video == null) {
          return const SizedBox.shrink();
        }

        return Dismissible(
          key: ValueKey('mini_${video.id}'),
          direction: DismissDirection.horizontal,
          onDismissed: (_) => music.stop(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Garis scrubber merah mengikuti progres waktu video
              Container(
                height: 2,
                color: Colors.white12,
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: music.progress,
                  child: Container(color: AppTheme.primaryRed),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () async {
                  final currentVideo = music.video;
                  final wasAudioOnly = music.audioOnly;
                  if (currentVideo == null) return;
                  final position = await music.getCurrentTime();
                  if (!context.mounted) return;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => VideoPlayerScreen(
                        video: currentVideo,
                        startAtSeconds: position,
                        audioOnly: wasAudioOnly,
                      ),
                    ),
                  );
                },
                child: Container(
                  height: 58,
                  color: AppTheme.darkCard,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Row(
                    children: [
                      // Mini 16:9 Live Video Player (atau thumbnail saat mode audio)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (music.controller != null)
                                IgnorePointer(
                                  child: YoutubePlayer(
                                    key: ValueKey('mini_player_${video.id}'),
                                    controller: music.controller!,
                                    aspectRatio: 16 / 9,
                                  ),
                                ),
                              if (music.audioOnly || music.controller == null)
                                video.thumbnailUrl.isNotEmpty
                                    ? CachedNetworkImage(
                                        imageUrl: video.thumbnailUrl,
                                        fit: BoxFit.cover,
                                        placeholder: (_, __) => Container(
                                            color: Colors.grey.shade900),
                                        errorWidget: (_, __, ___) => Container(
                                            color: Colors.grey.shade900),
                                      )
                                    : Container(color: Colors.grey.shade900),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),

                      // Video Title & Channel
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                if (music.audioOnly) ...[
                                  const Icon(Icons.graphic_eq,
                                      color: AppTheme.primaryRed, size: 13),
                                  const SizedBox(width: 4),
                                ],
                                Expanded(
                                  child: Text(
                                    video.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              video.channelTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.grey.shade400,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Play / Pause Toggle
                      IconButton(
                        icon: Icon(
                          music.isPlaying ? Icons.pause : Icons.play_arrow,
                          color: Colors.white,
                          size: 24,
                        ),
                        onPressed: () {
                          music.togglePlayPause();
                        },
                      ),

                      // Close Button
                      IconButton(
                        icon: const Icon(
                          Icons.close,
                          color: Colors.white70,
                          size: 20,
                        ),
                        onPressed: () {
                          music.stop();
                        },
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
