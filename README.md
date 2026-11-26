# AyoTube 🎬

Aplikasi YouTube client modern berbasis **Flutter** yang terinspirasi dari fitur-fitur **YouTube Vanced**. Menggunakan **YouTube Data API v3** untuk mengambil data video, channel, search, dan komentar secara resmi.

---

## ✨ Fitur Utama (Vanced Style)

- 🚫 **Bebas Iklan (Ad-Free Player)**: Pemutar video bersih tanpa jeda iklan video.
- 🖤 **Dark Mode & Pure AMOLED Theme**: Tampilan gelap standar dan opsi hitam pekat (AMOLED) hemat daya baterai.
- 🔍 **Pencarian Lengkap**: Fitur search video realtime dengan pagination.
- 🏷️ **Kategori Video**: Filter cepat kategori video (Music, Gaming, News, Sports, dsb).
- 📺 **Channel View**: Profil channel lengkap dengan subscriber, banner, dan daftar upload video.
- 💬 **Komentar & Deskripsi**: Tampilan komentar interaktif dan deskripsi yang bisa diperluas.
- 📱 **Picture in Picture & Responsif**: Mendukung PiP mode di Android dan orientasi layar.
- ⚡ **Shimmer Loading**: Tampilan placeholder skeleton loading yang mulus.

---

## 📁 Struktur Direktori

```
d:\MyTube
├── android/                   # Konfigurasi native Android (Manifest, Gradle)
├── assets/images/             # Asset gambar & ikon
├── lib/
│   ├── constants/             # Konfigurasi API endpoint & Key
│   │   └── api_constants.dart
│   ├── models/                # Data model (Video, Channel, Comment)
│   │   ├── video_model.dart
│   │   ├── channel_model.dart
│   │   └── comment_model.dart
│   ├── providers/             # State management (Provider)
│   │   ├── video_provider.dart
│   │   └── theme_provider.dart
│   ├── screens/               # Halaman UI
│   │   ├── home_screen.dart
│   │   ├── search_screen.dart
│   │   ├── video_player_screen.dart
│   │   ├── channel_screen.dart
│   │   └── settings_screen.dart
│   ├── services/              # Integrasi YouTube Data API v3
│   │   └── youtube_service.dart
│   ├── theme/                 # Palet warna & tema (Dark/AMOLED)
│   │   └── app_theme.dart
│   ├── utils/                 # Format utils (View count K/M/B, Durasi)
│   │   └── format_utils.dart
│   ├── widgets/               # Widget reusable (VideoCard, Shimmer)
│   │   ├── video_card.dart
│   │   └── shimmer_loading.dart
│   └── main.dart              # Entry point aplikasi
└── pubspec.yaml               # Dependensi Flutter
```

---

## 🔑 Konfigurasi YouTube Data API v3

1. Buka [Google Cloud Console](https://console.cloud.google.com/).
2. Buat project baru atau pilih project yang ada.
3. Masuk ke **APIs & Services** > **Library**, cari **YouTube Data API v3** dan klik **Enable**.
4. Masuk ke **Credentials**, klik **Create Credentials** > **API Key**.
5. Buka file [api_constants.dart](file:///d:/MyTube/lib/constants/api_constants.dart) dan masukkan API key kamu:
   ```dart
   static const String apiKey = 'PASTE_YOUR_API_KEY_HERE';
   ```

---

## 🚀 Cara Menjalankan

Pastikan Flutter SDK sudah terpasang di komputer kamu.

```bash
# 1. Pindah ke direktori project
cd d:\MyTube

# 2. Ambil semua paket dependensi
flutter pub get

# 3. Jalankan aplikasi di emulator atau HP terhubung
flutter run
```
