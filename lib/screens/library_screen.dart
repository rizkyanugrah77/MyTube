import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:mytube/models/video_model.dart';
import 'package:mytube/providers/auth_provider.dart';
import 'package:mytube/providers/library_provider.dart';
import 'package:mytube/screens/downloads_screen.dart';
import 'package:mytube/screens/settings_screen.dart';
import 'package:mytube/screens/video_player_screen.dart';
import 'package:mytube/theme/app_theme.dart';
import 'package:mytube/utils/format_utils.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<AuthProvider, LibraryProvider>(
      builder: (context, auth, library, _) {
        return Scaffold(
          backgroundColor: AppTheme.darkBg,
          body: ListView(
            padding: EdgeInsets.zero,
            children: [
              // Top Action Icons: Notification, Search, Settings
              _buildTopBar(context),

              if (!auth.isSignedIn) ...[
                _buildUnauthenticatedHeader(context, auth),
                const SizedBox(height: 16),
                _buildUnauthenticatedActionChips(context, auth),
              ] else ...[
                // Profile Section: Avatar, Name ("Rizky Anugrah"), Handle ("@rizkyanugrah9203 • Lihat channel >")
                _buildProfileSection(context, auth),
                const SizedBox(height: 16),
                // Action Chips Row: Ganti akun, Akun Google, Aktifkan Mode Samaran
                _buildActionChips(context, auth),
              ],

              const SizedBox(height: 22),

              // Histori Section: "Histori >" with horizontal video cards with red progress bar
              _buildHistoriSection(context, auth),

              const SizedBox(height: 22),

              // Download Section: video yang sudah diunduh, siap diputar kembali
              _buildDownloadSection(context, library),

              const SizedBox(height: 22),

              // Playlist Section: "Playlist >" and "+" icon with playlist cards
              _buildPlaylistSection(context, auth),

              const SizedBox(height: 16),

              // Menu Items: Video Anda, Download, Disimpan, Film, Kursus
              _buildMenuItem(Icons.smart_display_outlined, 'Video Anda', () {}),
              _buildMenuItem(
                Icons.download_outlined,
                'Download',
                () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const DownloadsScreen()),
                  );
                },
              ),
              _buildMenuItem(
                Icons.playlist_add,
                'Disimpan',
                () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const SavedVideosScreen()),
                  );
                },
              ),
              _buildMenuItem(Icons.movie_outlined, 'Film', () {}),
              _buildMenuItem(Icons.school_outlined, 'Kursus', () {}),

              const SizedBox(height: 32),
            ],
          ),
        );
      },
    );
  }

  // Top action bar matching Image 1
  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 8, 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined,
                size: 24, color: Colors.white),
            onPressed: () {},
            padding: const EdgeInsets.all(8),
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.search, size: 24, color: Colors.white),
            onPressed: () {},
            padding: const EdgeInsets.all(8),
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.settings_outlined,
                size: 24, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
            padding: const EdgeInsets.all(8),
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  // Profile Section matching Image 1:
  // Circular Avatar on left
  // "Rizky Anugrah" (bold, 22sp)
  // "@rizkyanugrah9203 • Lihat channel >"
  Widget _buildProfileSection(BuildContext context, AuthProvider auth) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          // Avatar
          ClipOval(
            child: (auth.photoUrl != null && auth.photoUrl!.isNotEmpty)
                ? CachedNetworkImage(
                    imageUrl: auth.photoUrl!,
                    width: 58,
                    height: 58,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => _profileAvatarPlaceholder(),
                    errorWidget: (_, __, ___) => _profileAvatarPlaceholder(),
                  )
                : _profileAvatarPlaceholder(),
          ),
          const SizedBox(width: 14),

          // Name and handle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  auth.displayName,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Text(
                      auth.handle,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.grey.shade400,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '•',
                      style:
                          TextStyle(color: Colors.grey.shade500, fontSize: 12),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () {},
                      child: Row(
                        children: [
                          Text(
                            'Lihat channel',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.grey.shade400,
                            ),
                          ),
                          Icon(Icons.chevron_right,
                              size: 17, color: Colors.grey.shade400),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  auth.session.isGoogleAuthenticated
                      ? 'Sesi ${_shortSessionId(auth.session.sessionId)} • Cookie Google aktif'
                      : 'Sesi lokal • Cookie aktif',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _shortSessionId(String sessionId) {
    if (sessionId.length <= 14) return sessionId;
    return '${sessionId.substring(0, 14)}...';
  }

  Widget _profileAvatarPlaceholder() {
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        color: Colors.grey.shade800,
        shape: BoxShape.circle,
      ),
      child: const Center(
        child: Icon(Icons.person, color: Colors.white70, size: 36),
      ),
    );
  }

  // 3 Action chips matching Image 1:
  // [Switch account icon] "Ganti akun"
  // [G icon] "Akun Google"
  // [Incognito icon] "Aktifkan Mode Samaran"
  Widget _buildActionChips(BuildContext context, AuthProvider auth) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _actionChip(
              icon: Icons.account_box_outlined,
              label: 'Ganti akun',
              onTap: () => _showAccountModal(context, auth),
            ),
            const SizedBox(width: 8),
            _actionChip(
              googleIcon: true,
              label: 'Akun Google',
              onTap: () => _showAccountModal(context, auth),
            ),
            const SizedBox(width: 8),
            _actionChip(
              icon: Icons.visibility_off_outlined,
              label: 'Aktifkan Mode Samaran',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Mode Samaran diaktifkan'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionChip({
    IconData? icon,
    bool googleIcon = false,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: AppTheme.darkCard,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade800, width: 0.6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (googleIcon)
              const Text(
                'G',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
              )
            else if (icon != null)
              Icon(icon, size: 17, color: Colors.white),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Histori Section matching Image 1:
  // "Histori >"
  // Video 1: "YOUNG AVENGERS (CHA...", "keramagz", red progress bar at bottom of thumbnail, duration "12.42"
  // Video 2: "Shorts", "6 kali ditonton"
  // Video 3: "KAKINYA A... UDAH ENA...", "Jejak Kuliner", red progress bar, duration "50.15"
  Widget _buildHistoriSection(BuildContext context, AuthProvider auth) {
    final history = auth.watchHistory;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title: "Histori >"
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Text(
                'Histori',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right, color: Colors.grey.shade400, size: 22),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Horizontal list or empty state
        if (history.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.history, color: Colors.grey, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Video yang Anda tonton akan muncul di sini.',
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                  ),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 165,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: history.length,
              itemBuilder: (context, index) {
                final video = history[index];
                final bool isShort = video.title == 'Shorts' ||
                    video.channelTitle == 'Shorts' ||
                    video.channelTitle == '6 kali ditonton';

                return _buildHistoriCard(context, video, isShort: isShort);
              },
            ),
          ),
      ],
    );
  }

  Widget _buildHistoriCard(BuildContext context, VideoModel video,
      {bool isShort = false}) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => VideoPlayerScreen(video: video),
          ),
        );
      },
      child: Container(
        width: 145,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail with red progress bar on bottom edge
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Stack(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: video.thumbnailUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: video.thumbnailUrl,
                            fit: BoxFit.cover,
                            placeholder: (_, __) =>
                                Container(color: Colors.grey.shade900),
                            errorWidget: (_, __, ___) =>
                                Container(color: Colors.grey.shade800),
                          )
                        : Container(color: Colors.grey.shade900),
                  ),

                  // Red progress bar at the bottom of the thumbnail matching Image 1
                  if (!isShort)
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      height: 3,
                      child: Container(
                        color: Colors.grey.shade800,
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: 0.65, // Watched progress
                          child: Container(color: AppTheme.primaryRed),
                        ),
                      ),
                    ),

                  // Duration badge or Shorts badge on bottom right
                  Positioned(
                    bottom: isShort ? 6 : 8,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: isShort
                          ? const Icon(Icons.bolt,
                              color: Colors.white, size: 14)
                          : Text(
                              video.duration.isNotEmpty
                                  ? FormatUtils.formatDuration(video.duration)
                                  : '12.42',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),

            // Title & 3-dot menu
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    video.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      height: 1.25,
                    ),
                  ),
                ),
                const Icon(Icons.more_vert, color: Colors.grey, size: 16),
              ],
            ),
            const SizedBox(height: 2),

            // Channel title
            Text(
              isShort ? '6 kali ditonton' : video.channelTitle,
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
    );
  }

  // Download Section: daftar video yang sudah diunduh, bisa diputar kembali
  Widget _buildDownloadSection(BuildContext context, LibraryProvider library) {
    final downloads = library.downloads;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const DownloadsScreen()),
              );
            },
            child: Row(
              children: [
                const Text(
                  'Download',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right,
                    color: Colors.grey.shade400, size: 22),
                const Spacer(),
                if (downloads.isNotEmpty)
                  Text(
                    '${downloads.length} video',
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (downloads.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.download_outlined,
                    color: Colors.grey, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Video yang Anda unduh akan muncul di sini.',
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                  ),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 165,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: downloads.length,
              itemBuilder: (context, index) =>
                  _buildDownloadCard(context, downloads[index], library),
            ),
          ),
      ],
    );
  }

  Widget _buildDownloadCard(
      BuildContext context, VideoModel video, LibraryProvider library) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => VideoPlayerScreen(video: video),
          ),
        );
      },
      child: Container(
        width: 145,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Stack(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: video.thumbnailUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: video.thumbnailUrl,
                            fit: BoxFit.cover,
                            placeholder: (_, __) =>
                                Container(color: Colors.grey.shade900),
                            errorWidget: (_, __, ___) =>
                                Container(color: Colors.grey.shade800),
                          )
                        : Container(color: Colors.grey.shade900),
                  ),

                  // Tombol download aktif (hapus dari unduhan)
                  Positioned(
                    top: 4,
                    right: 4,
                    child: GestureDetector(
                      onTap: () => library.removeDownload(video.id),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.7),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.download_done,
                          color: AppTheme.primaryRed,
                          size: 16,
                        ),
                      ),
                    ),
                  ),

                  if (video.duration.isNotEmpty)
                    Positioned(
                      bottom: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Text(
                          FormatUtils.formatDuration(video.duration),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              video.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                height: 1.25,
              ),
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
    );
  }

  // Playlist Section matching Image 1:
  // "Playlist >" and "+" icon on the right
  // Card 1: "Video yang disukai", subtitle "Pribadi", badge thumbs up + "107"
  // Card 2: "Video Shorts Tersimpan", subtitle "Pribadi", badge Shorts icon + "1"
  // Card 3: "Watch later", subtitle "Pribadi", badge clock
  Widget _buildPlaylistSection(BuildContext context, AuthProvider auth) {
    if (!auth.isSignedIn) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Text(
                  'Playlist',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right,
                    color: Colors.grey.shade400, size: 22),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.darkCard,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade800, width: 0.6),
              ),
              child: Row(
                children: [
                  const Icon(Icons.playlist_play, color: Colors.grey, size: 30),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Login untuk melihat atau membuat playlist Anda.',
                      style:
                          TextStyle(color: Colors.grey.shade400, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title: "Playlist >" and "+"
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Text(
                'Playlist',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right, color: Colors.grey.shade400, size: 22),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.add, color: Colors.white, size: 22),
                onPressed: () {},
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Horizontal playlists
        SizedBox(
          height: 165,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              // Card 1: Video yang disukai (badge: thumbs up + 107)
              _buildPlaylistCard(
                title: 'Video yang\ndisukai',
                subtitle: 'Pribadi',
                badgeText: '107',
                badgeIcon: Icons.thumb_up_outlined,
                thumbnailUrl: auth.watchHistory.isNotEmpty
                    ? auth.watchHistory.first.thumbnailUrl
                    : '',
              ),

              // Card 2: Video Shorts Tersimpan (badge: Shorts icon + 1)
              _buildPlaylistCard(
                title: 'Video Shorts\nTersimpan',
                subtitle: 'Pribadi',
                badgeText: '1',
                badgeIcon: Icons.bolt,
                thumbnailUrl: auth.watchHistory.length > 1
                    ? auth.watchHistory[1].thumbnailUrl
                    : '',
              ),

              // Card 3: Watch later (badge: clock)
              _buildPlaylistCard(
                title: 'Watch later',
                subtitle: 'Pribadi',
                badgeText: '',
                badgeIcon: Icons.watch_later_outlined,
                thumbnailUrl: auth.watchHistory.length > 2
                    ? auth.watchHistory[2].thumbnailUrl
                    : '',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPlaylistCard({
    required String title,
    required String subtitle,
    required String badgeText,
    required IconData badgeIcon,
    required String thumbnailUrl,
  }) {
    return Container(
      width: 145,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Thumbnail with overlay badge on bottom right
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: thumbnailUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: thumbnailUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, __) =>
                              Container(color: Colors.grey.shade900),
                          errorWidget: (_, __, ___) =>
                              Container(color: Colors.grey.shade800),
                        )
                      : Container(
                          color: Colors.grey.shade800,
                          child: const Center(
                            child: Icon(Icons.playlist_play,
                                color: Colors.grey, size: 32),
                          ),
                        ),
                ),

                // Badge overlay on bottom right matching Image 1
                Positioned(
                  bottom: 6,
                  right: 6,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(badgeIcon, color: Colors.white, size: 12),
                        if (badgeText.isNotEmpty) ...[
                          const SizedBox(width: 3),
                          Text(
                            badgeText,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),

          // Title & 3 dots
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    height: 1.25,
                  ),
                ),
              ),
              const Icon(Icons.more_vert, color: Colors.grey, size: 16),
            ],
          ),
          const SizedBox(height: 2),

          // Subtitle
          Text(
            subtitle,
            style: TextStyle(
              color: Colors.grey.shade400,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnauthenticatedHeader(BuildContext context, AuthProvider auth) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: Colors.grey.shade900,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.grey.shade800, width: 1),
                ),
                child: Icon(
                  Icons.person_outline,
                  color: Colors.grey.shade400,
                  size: 36,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Dapatkan pengalaman terbaik di YouTube',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Login untuk menyukai video, memberi komentar, membuat playlist, dan subscribe.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade400,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 38,
            child: ElevatedButton.icon(
              onPressed:
                  auth.isLoading ? null : () => _showLoginForm(context, auth),
              icon: auth.isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black,
                      ),
                    )
                  : const Icon(Icons.account_circle_outlined,
                      size: 20, color: Colors.black),
              label: Text(
                auth.isLoading ? 'Menghubungkan...' : 'Login',
                style: const TextStyle(
                  color: Colors.black,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3EA6FF),
                foregroundColor: Colors.black,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(19),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnauthenticatedActionChips(
      BuildContext context, AuthProvider auth) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _actionChip(
              icon: Icons.visibility_off_outlined,
              label: 'Aktifkan Mode Samaran',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Mode Samaran diaktifkan'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
            const SizedBox(width: 8),
            _actionChip(
              icon: Icons.help_outline,
              label: 'Bantuan & masukan',
              onTap: () {},
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showLoginForm(BuildContext context, AuthProvider auth) async {
    final signedIn = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.darkCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => const _GoogleAccountForm(),
    );

    if (!context.mounted || signedIn != true) return;

    final session = auth.session;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Terhubung ke ${auth.displayName} • Google Play Services, cookie & sesi ${_shortSessionId(session.sessionId)} aktif',
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _showAccountModal(BuildContext context, AuthProvider auth) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.darkCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade700,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                if (auth.isSignedIn) ...[
                  ListTile(
                    leading: ClipOval(
                      child:
                          (auth.photoUrl != null && auth.photoUrl!.isNotEmpty)
                              ? CachedNetworkImage(
                                  imageUrl: auth.photoUrl!,
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover,
                                  errorWidget: (_, __, ___) =>
                                      _profileAvatarPlaceholder(),
                                )
                              : _profileAvatarPlaceholder(),
                    ),
                    title: Text(
                      auth.displayName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      auth.email,
                      style: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const Divider(color: Colors.white10),
                  ListTile(
                    leading: const Icon(Icons.manage_accounts_outlined,
                        color: Colors.white),
                    title: const Text('Kelola Akun Google',
                        style: TextStyle(color: Colors.white)),
                    onTap: () => Navigator.pop(ctx),
                  ),
                  ListTile(
                    leading: const Icon(Icons.logout, color: Colors.redAccent),
                    title: const Text('Keluar / Logout',
                        style: TextStyle(color: Colors.redAccent)),
                    onTap: () async {
                      Navigator.pop(ctx);
                      await auth.signOut();
                    },
                  ),
                ] else ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Akun',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    leading: const Icon(Icons.login, color: Color(0xFF3EA6FF)),
                    title: const Text('Login dengan Akun Google',
                        style: TextStyle(color: Colors.white)),
                    subtitle: Text('Form email & kata sandi Google',
                        style: TextStyle(
                            color: Colors.grey.shade400, fontSize: 12)),
                    onTap: () async {
                      Navigator.pop(ctx);
                      await _showLoginForm(context, auth);
                    },
                  ),
                  ListTile(
                    leading:
                        const Icon(Icons.person_add_alt, color: Colors.white70),
                    title: const Text('Login sebagai Pengguna Demo',
                        style: TextStyle(color: Colors.white)),
                    subtitle: Text('Rizky Anugrah (Demo)',
                        style: TextStyle(
                            color: Colors.grey.shade400, fontSize: 12)),
                    onTap: () async {
                      Navigator.pop(ctx);
                      await auth.loginAs(
                        name: 'Rizky Anugrah',
                        email: 'rizkyanugrah9203@gmail.com',
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  // Menu items matching Image 1:
  // Video Anda, Download, Film, Kursus
  Widget _buildMenuItem(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: Colors.white, size: 24),
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 15,
          fontWeight: FontWeight.w400,
        ),
      ),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 0),
      visualDensity: const VisualDensity(vertical: -1),
    );
  }
}

class _GoogleAccountForm extends StatefulWidget {
  const _GoogleAccountForm();

  @override
  State<_GoogleAccountForm> createState() => _GoogleAccountFormState();
}

class _GoogleAccountFormState extends State<_GoogleAccountForm> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _error = 'Masukkan alamat email Google yang valid.');
      return;
    }
    if (password.length < 6) {
      setState(() => _error = 'Kata sandi minimal 6 karakter.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final auth = context.read<AuthProvider>();
    final success =
        await auth.authenticateAndSync(email: email, password: password);

    if (!mounted) return;

    if (success) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _submitting = false;
        _error = auth.loginError ?? 'Gagal masuk. Coba lagi.';
      });
    }
  }

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
      prefixIcon: Icon(icon, color: Colors.grey.shade400, size: 20),
      suffixIcon: suffix,
      filled: true,
      fillColor: AppTheme.darkBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade800, width: 0.8),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF3EA6FF), width: 1.2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade700,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Text(
                        'G',
                        style: TextStyle(
                          color: Color(0xFF4285F4),
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Masuk dengan Akun Google',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Akun akan terhubung ke Google Play Services beserta cookie dan sesinya.',
                          style: TextStyle(
                            color: Colors.grey.shade400,
                            fontSize: 12,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                enabled: !_submitting,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                cursorColor: const Color(0xFF3EA6FF),
                decoration: _fieldDecoration(
                  label: 'Email Google',
                  icon: Icons.alternate_email,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                enabled: !_submitting,
                onSubmitted: (_) => _submit(),
                style: const TextStyle(color: Colors.white, fontSize: 14),
                cursorColor: const Color(0xFF3EA6FF),
                decoration: _fieldDecoration(
                  label: 'Kata sandi',
                  icon: Icons.lock_outline,
                  suffix: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: Colors.grey.shade400,
                      size: 20,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.error_outline,
                        color: Colors.redAccent, size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                height: 44,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3EA6FF),
                    disabledBackgroundColor: Colors.grey.shade700,
                    foregroundColor: Colors.black,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                  ),
                  child: _submitting
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.black,
                              ),
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Menghubungkan akun...',
                              style: TextStyle(
                                color: Colors.black,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        )
                      : const Text(
                          'Masuk & Hubungkan',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Kata sandi hanya dipakai untuk verifikasi sesi dan tidak disimpan di perangkat.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 11,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
