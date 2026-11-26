import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mytube/providers/theme_provider.dart';
import 'package:mytube/theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  late final List<_SettingsCategory> _categories = [
    _SettingsCategory(
      id: 'about',
      title: 'Tentang',
      icon: Icons.info_outline,
      builder: (context) => const _AboutSubPage(),
    ),
    _SettingsCategory(
      id: 'ads',
      title: 'Iklan',
      icon: Icons.campaign_outlined,
      builder: (context) => const _ToggleSubPage(
        title: 'Iklan',
        items: [
          _SettingToggleConfig(
            prefKey: 'revanced_hide_video_ads',
            title: 'Sembunyikan iklan video',
            subtitle: 'Blokir iklan yang diputar sebelum atau saat video berlangsung',
            defaultValue: true,
          ),
          _SettingToggleConfig(
            prefKey: 'revanced_hide_home_ads',
            title: 'Sembunyikan iklan beranda',
            subtitle: 'Hapus banner dan kartu promosi di halaman beranda',
            defaultValue: true,
          ),
          _SettingToggleConfig(
            prefKey: 'revanced_hide_merch',
            title: 'Sembunyikan banner merchandise',
            subtitle: 'Sembunyikan rak merchandise kreator di bawah pemutar',
            defaultValue: true,
          ),
        ],
      ),
    ),
    _SettingsCategory(
      id: 'alt_thumbnails',
      title: 'Thumbnail alternatif',
      icon: Icons.adjust_outlined,
      builder: (context) => const _ToggleSubPage(
        title: 'Thumbnail alternatif',
        items: [
          _SettingToggleConfig(
            prefKey: 'revanced_dearrow',
            title: 'Gunakan thumbnail DeArrow',
            subtitle: 'Ganti thumbnail clickbait dengan cuplikan video asli',
            defaultValue: false,
          ),
          _SettingToggleConfig(
            prefKey: 'revanced_alt_thumb_still',
            title: 'Thumbnail statis berkualitas tinggi',
            subtitle: 'Selalu muat thumbnail resolusi HD',
            defaultValue: true,
          ),
        ],
      ),
    ),
    _SettingsCategory(
      id: 'feed',
      title: 'Umpan',
      icon: Icons.dynamic_feed_outlined,
      builder: (context) => const _ToggleSubPage(
        title: 'Umpan',
        items: [
          _SettingToggleConfig(
            prefKey: 'revanced_hide_mixes',
            title: 'Sembunyikan playlist Mix',
            subtitle: 'Hapus kartu Mix otomatis dari umpan beranda',
            defaultValue: false,
          ),
          _SettingToggleConfig(
            prefKey: 'revanced_hide_surveys',
            title: 'Sembunyikan survei umpan',
            subtitle: 'Jangan tampilkan kartu survei YouTube di beranda',
            defaultValue: true,
          ),
          _SettingToggleConfig(
            prefKey: 'revanced_hide_info_cards',
            title: 'Sembunyikan panel informasi',
            subtitle: 'Hapus kotak konteks informasi di bawah video',
            defaultValue: false,
          ),
        ],
      ),
    ),
    _SettingsCategory(
      id: 'general',
      title: 'Umum',
      icon: Icons.settings_outlined,
      builder: (context) => const _GeneralSubPage(),
    ),
    _SettingsCategory(
      id: 'player',
      title: 'Pemutar',
      icon: Icons.tune,
      builder: (context) => const _ToggleSubPage(
        title: 'Pemutar',
        items: [
          _SettingToggleConfig(
            prefKey: 'revanced_pip',
            title: 'Picture-in-Picture (PiP)',
            subtitle: 'Pemutar mengambang saat keluar dari aplikasi',
            defaultValue: true,
          ),
          _SettingToggleConfig(
            prefKey: 'revanced_background_play',
            title: 'Pemutaran latar belakang',
            subtitle: 'Tetap putar audio saat layar mati atau pindah aplikasi',
            defaultValue: true,
          ),
          _SettingToggleConfig(
            prefKey: 'revanced_autoplay',
            title: 'Nonaktifkan putar otomatis',
            subtitle: 'Jangan putar video berikutnya secara otomatis',
            defaultValue: false,
          ),
        ],
      ),
    ),
    _SettingsCategory(
      id: 'shorts',
      title: 'Shorts',
      icon: Icons.smart_display_outlined,
      builder: (context) => const _ToggleSubPage(
        title: 'Shorts',
        items: [
          _SettingToggleConfig(
            prefKey: 'revanced_hide_shorts_home',
            title: 'Sembunyikan Shorts di beranda',
            subtitle: 'Hapus rak Shorts dari halaman beranda',
            defaultValue: false,
          ),
          _SettingToggleConfig(
            prefKey: 'revanced_hide_shorts_subs',
            title: 'Sembunyikan Shorts di langganan',
            subtitle: 'Hapus video Shorts dari tab langganan',
            defaultValue: false,
          ),
        ],
      ),
    ),
    _SettingsCategory(
      id: 'seekbar',
      title: 'Seekbar',
      icon: Icons.linear_scale,
      builder: (context) => const _ToggleSubPage(
        title: 'Seekbar',
        items: [
          _SettingToggleConfig(
            prefKey: 'revanced_seekbar_tapping',
            title: 'Aktifkan ketuk seekbar',
            subtitle: 'Ketuk langsung titik mana saja pada seekbar untuk melompat',
            defaultValue: true,
          ),
          _SettingToggleConfig(
            prefKey: 'revanced_hide_seekbar_thumb',
            title: 'Sembunyikan titik thumbnail seekbar',
            subtitle: 'Tampilkan seekbar minimalis tanpa pratinjau',
            defaultValue: false,
          ),
        ],
      ),
    ),
    _SettingsCategory(
      id: 'swipe_controls',
      title: 'Kontrol usap',
      icon: Icons.swipe_outlined,
      builder: (context) => const _ToggleSubPage(
        title: 'Kontrol usap',
        items: [
          _SettingToggleConfig(
            prefKey: 'revanced_swipe_brightness',
            title: 'Usap untuk kecerahan',
            subtitle: 'Geser vertikal di sisi kiri pemutar untuk atur kecerahan',
            defaultValue: true,
          ),
          _SettingToggleConfig(
            prefKey: 'revanced_swipe_volume',
            title: 'Usap untuk volume',
            subtitle: 'Geser vertikal di sisi kanan pemutar untuk atur volume',
            defaultValue: true,
          ),
        ],
      ),
    ),
    _SettingsCategory(
      id: 'ryd',
      title: 'Return YouTube Dislike',
      icon: Icons.thumb_down_outlined,
      builder: (context) => const _ToggleSubPage(
        title: 'Return YouTube Dislike',
        items: [
          _SettingToggleConfig(
            prefKey: 'revanced_ryd_enabled',
            title: 'Aktifkan Return YouTube Dislike',
            subtitle: 'Tampilkan kembali jumlah tidak suka pada video',
            defaultValue: true,
          ),
          _SettingToggleConfig(
            prefKey: 'revanced_ryd_shorts',
            title: 'Tampilkan di Shorts',
            subtitle: 'Perkirakan jumlah tidak suka pada pemutar Shorts',
            defaultValue: true,
          ),
        ],
      ),
    ),
    _SettingsCategory(
      id: 'sponsorblock',
      title: 'SponsorBlock',
      icon: Icons.shield_outlined,
      builder: (context) => const _ToggleSubPage(
        title: 'SponsorBlock',
        items: [
          _SettingToggleConfig(
            prefKey: 'revanced_sb_enabled',
            title: 'Aktifkan SponsorBlock',
            subtitle: 'Lewati segmen sponsor, intro, dan outro secara otomatis',
            defaultValue: true,
          ),
          _SettingToggleConfig(
            prefKey: 'revanced_sb_toast',
            title: 'Tampilkan notifikasi lewati segmen',
            subtitle: 'Munculkan pesan singkat saat segmen dilewati',
            defaultValue: true,
          ),
        ],
      ),
    ),
    _SettingsCategory(
      id: 'misc',
      title: 'Lain-lain',
      icon: Icons.dashboard_outlined,
      builder: (context) => const _ToggleSubPage(
        title: 'Lain-lain',
        items: [
          _SettingToggleConfig(
            prefKey: 'revanced_spoof_client',
            title: 'Spoof klien pemutar',
            subtitle: 'Mencegah buffering atau pembatasan pemutaran',
            defaultValue: true,
          ),
          _SettingToggleConfig(
            prefKey: 'revanced_external_download',
            title: 'Tombol unduh eksternal',
            subtitle: 'Tampilkan pintasan unduh di bawah pemutar video',
            defaultValue: false,
          ),
        ],
      ),
    ),
    _SettingsCategory(
      id: 'video',
      title: 'Video',
      icon: Icons.video_settings_outlined,
      builder: (context) => const _ToggleSubPage(
        title: 'Video',
        items: [
          _SettingToggleConfig(
            prefKey: 'revanced_default_quality_360',
            title: 'Kualitas default Auto 360p',
            subtitle: 'Hemat kuota & pemutaran lebih lancar saat mulai',
            defaultValue: true,
          ),
          _SettingToggleConfig(
            prefKey: 'revanced_remember_speed',
            title: 'Ingat kecepatan pemutaran',
            subtitle: 'Simpan kecepatan terakhir yang dipilih untuk video berikutnya',
            defaultValue: false,
          ),
        ],
      ),
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _searchQuery.isEmpty
        ? _categories
        : _categories
            .where((c) =>
                c.title.toLowerCase().contains(_searchQuery.toLowerCase()))
            .toList();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            if (_isSearching) {
              setState(() {
                _isSearching = false;
                _searchQuery = '';
                _searchController.clear();
              });
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white, fontSize: 18),
                cursorColor: Colors.white,
                decoration: const InputDecoration(
                  hintText: 'Cari pengaturan...',
                  hintStyle: TextStyle(color: Colors.white54, fontSize: 18),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              )
            : const Text(
                'AyoTube',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
        actions: [
          if (!_isSearching)
            IconButton(
              icon: const Icon(Icons.search, color: Colors.white, size: 24),
              onPressed: () {
                setState(() {
                  _isSearching = true;
                });
              },
            )
          else if (_searchQuery.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 22),
              onPressed: () {
                setState(() {
                  _searchQuery = '';
                  _searchController.clear();
                });
              },
            ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          final item = filtered[index];
          return InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: item.builder),
              );
            },
            splashColor: Colors.white12,
            highlightColor: Colors.white10,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  Icon(
                    item.icon,
                    color: Colors.white,
                    size: 24,
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: Text(
                      item.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SettingsCategory {
  final String id;
  final String title;
  final IconData icon;
  final WidgetBuilder builder;

  const _SettingsCategory({
    required this.id,
    required this.title,
    required this.icon,
    required this.builder,
  });
}

class _SettingToggleConfig {
  final String prefKey;
  final String title;
  final String subtitle;
  final bool defaultValue;

  const _SettingToggleConfig({
    required this.prefKey,
    required this.title,
    required this.subtitle,
    required this.defaultValue,
  });
}

class _ToggleSubPage extends StatefulWidget {
  final String title;
  final List<_SettingToggleConfig> items;

  const _ToggleSubPage({
    required this.title,
    required this.items,
  });

  @override
  State<_ToggleSubPage> createState() => _ToggleSubPageState();
}

class _ToggleSubPageState extends State<_ToggleSubPage> {
  final Map<String, bool> _values = {};
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      for (final item in widget.items) {
        _values[item.prefKey] = prefs.getBool(item.prefKey) ?? item.defaultValue;
      }
      _loaded = true;
    });
  }

  Future<void> _updatePref(String key, bool value) async {
    setState(() {
      _values[key] = value;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          widget.title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: !_loaded
          ? const Center(
              child: CircularProgressIndicator(color: Colors.white),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: widget.items.length,
              itemBuilder: (context, index) {
                final item = widget.items[index];
                final currentValue = _values[item.prefKey] ?? item.defaultValue;
                return SwitchListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                  title: Text(
                    item.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      item.subtitle,
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  value: currentValue,
                  activeThumbColor: AppTheme.primaryRed,
                  onChanged: (val) => _updatePref(item.prefKey, val),
                );
              },
            ),
    );
  }
}

class _GeneralSubPage extends StatelessWidget {
  const _GeneralSubPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Umum',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              SwitchListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                title: const Text(
                  'Tema Gelap AMOLED',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
                subtitle: Text(
                  'Latar belakang hitam pekat untuk layar OLED',
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                ),
                value: themeProvider.isAmoled,
                onChanged: (_) => themeProvider.toggleAmoled(),
                activeThumbColor: AppTheme.primaryRed,
              ),
              ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                leading: const Icon(Icons.language, color: Colors.white),
                title: const Text(
                  'Wilayah',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
                subtitle: Text(
                  'Indonesia (ID)',
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AboutSubPage extends StatelessWidget {
  const _AboutSubPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Tentang',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryRed,
                borderRadius: BorderRadius.circular(8),
              ),
              child:
                  const Icon(Icons.play_arrow, color: Colors.white, size: 22),
            ),
            title: const Text(
              'AyoTube v1.0.0',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
            subtitle: Text(
              'YouTube AdBlock Alternative built with Rizky Anugrah',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
