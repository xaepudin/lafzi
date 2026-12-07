# Pengembangan

Catatan setup lokal, build, struktur kode, dan pengujian. Untuk cara kerja internalnya lihat [architecture.md](architecture.md), dan untuk pipeline rilis lihat [deployment.md](deployment.md).

## Kebutuhan lingkungan

- Flutter 3.47+ (Dart 3.13+)
- Android SDK 36 dan JDK 17+ (target Android, minimal API 24)
- Xcode 27 dan CocoaPods (target iOS/macOS)
- Untuk web: server statis yang mengirim `.wasm` dengan MIME `application/wasm` (`flutter run -d chrome` sudah otomatis melakukan ini)

## Menjalankan secara lokal

```bash
flutter pub get
flutter run                 # perangkat default
flutter run -d <device-id>  # perangkat tertentu (cek dengan `flutter devices`)
flutter run -d chrome       # target web
```

## Identitas aplikasi

- Android Application ID / namespace: `com.xaepudin.lafzi`
- iOS / macOS Bundle ID: `com.xaepudin.lafzi`
- Nama aplikasi: `Lafzi`
- Method channel suara Android: `com.xaepudin.lafzi/speech`

Package ID sengaja dibuat berbeda dari Lafzi Android asli (`org.lafzi.lafzi`) supaya keduanya bisa dipasang bersamaan. Kalau perlu mengubah identitas ini, perbarui `android/app/build.gradle.kts`, `MainActivity.kt` (dan struktur direktori `kotlin/`), `ios/Runner.xcodeproj/project.pbxproj`, `macos/Runner/Configs/AppInfo.xcconfig`, `macos/Runner.xcodeproj/project.pbxproj`, serta `lib/search/speech_service.dart`.

## Build

### Android

```bash
flutter build apk --debug
flutter build apk --release
flutter build apk --release --split-per-abi
flutter build appbundle --release
```

Kalau `android/key.properties` tersedia (tidak di-commit ke git), build release otomatis memakai keystore tersebut; kalau tidak ada, fallback ke debug key. Contoh isi `android/key.properties`:

```properties
storeFile=/path/ke/upload-keystore.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

R8/code shrinking dimatikan (`shrink=false`) karena beberapa plugin Flutter masih mengandalkan signature Kotlin utuh untuk pemanggilan reflektif Pigeon.

### iOS dan macOS

```bash
flutter build ios --simulator
flutter build ios --release --no-codesign
flutter build macos --release
```

Build macOS lokal ditandatangani ad-hoc (`CODE_SIGN_IDENTITY = "-"`). Untuk distribusi App Store atau perangkat iOS fisik, siapkan sertifikat dan provisioning profile Apple Developer.

### Web

```bash
flutter build web --release --no-web-resources-cdn
```

Flag `--no-web-resources-cdn` wajib dipakai agar CanvasKit dan font disajikan dari origin yang sama sehingga bisa di-cache oleh `web/sw.js` untuk mode offline. Keluaran ada di `build/web`. (Dry run `--wasm` juga sudah lulus bila suatu saat ingin beralih ke Skwasm.)

`web/sqlite3.wasm` adalah build custom dengan FTS3/FTS4. Setiap kali versi paket `sqlite3` di `pubspec.yaml` diubah, bangun ulang berkas wasm-nya:

```bash
tool/build_sqlite3_wasm.sh
```

## Platform lain

Linux dan Windows belum dikonfigurasi. Keduanya butuh konfigurasi `sqflite_common_ffi` dengan SQLite ber-FTS4, dan Linux belum didukung oleh plugin `speech_to_text`.

## Pengujian

```bash
flutter analyze
flutter test
```

Tes integrasi di perangkat atau emulator Android:

```bash
flutter test integration_test/app_test.dart -d <device-id>
```

Ringkasan cakupan tes saat ini (47 unit & widget test):

- Normalisasi kueri Latin (vektor uji dari versi Android), ekstraksi trigram, pemeringkatan LIS, dan highlight.
- Pencarian Latin & Arab terhadap `assets/databases/lafzi.sqlite`, termasuk batching/caching `getIndexPosts` dan `includeMapping: false`.
- Kesetaraan hasil antara adapter `sqflite` dan `sqlite3` (`test/sqlite3_database_test.dart`).
- Widget `AyatCard`, `ShareImageCard`, `ExampleList`, `OnboardingOverlay`, `SettingsScreen`, `SettingsController` (termasuk ukuran huruf Arab), `RecentSearchesStore`, dan pembersihan transkrip `SpeechService`.

## Struktur kode

```text
lib/
  main.dart                 Entry point: muat pengaturan & cek/buka database
  app.dart                  MaterialApp, tema terang/gelap, lokalisasi
  core/
    app_colors.dart         Palet editorial terang/gelap dan ThemeExtension LafziColors
    app_strings.dart        Semua teks UI bahasa Indonesia
    app_theme.dart          ThemeData, InkRipple, dan transisi halaman slide ringan
    arabic_text_style.dart  Style MeQuran dan deteksi karakter non-ASCII
    platform_capabilities.dart  Flag fitur per platform (mis. pencarian suara)
  data/
    ayat_db.dart            Antarmuka SQL read-only bersama
    ayat_db_sqflite.dart    Adapter SQLite native (sqflite)
    ayat_db_sqlite3.dart    Adapter SQLite web (sqlite3 wasm)
    ayat_repository.dart    Query ayat, batch/cache posting trigram, FTS4 Arab
    database_metadata.dart  Konstanta aset, versi DB, dan nama berkas wasm
    database_service*.dart  Inisialisasi DB native (salin aset) & web (parallel wasm+DB)
    onboarding_store.dart   Status panduan awal
    recent_searches_store.dart  Riwayat 6 pencarian terakhir
    settings_controller.dart    Pengaturan vokal, terjemahan, kesamaan, ukuran Arab
  models/                   Model AyatQuran, FoundDocument, HighlightPosition, dll.
  search/                   Normalisasi, trigram, skor, highlight, search engine, speech
  screens/                  Splash, beranda, detail ayat, pengaturan, bantuan, tentang
  share/                    Berbagi teks/gambar dan unduh gambar (native & web)
  widgets/                  AyatCard, ExampleList, HighlightedArabicText,
                            OnboardingOverlay, ReadingColumn, ShareAyatSheet, ShareImageCard
assets/
  databases/lafzi.sqlite    Database Al-Qur'an dan indeks pencarian
  fonts/me_quran.ttf        Font Arab MeQuran
  images/                   Ikon aplikasi, logo toolbar, mark GitHub
docs/
  screenshots/              Tangkapan layar untuk README
tool/
  build_sqlite3_wasm.sh     Skrip build sqlite3.wasm dengan FTS3/FTS4
web/
  index.html                Layar muat awal & registrasi service worker
  flutter_bootstrap.js      Bootstrap Flutter (matikan SW bawaan)
  sw.js                     Service worker cache offline
  404.html                  Halaman 404 Cloudflare Pages
  sqlite3.wasm              SQLite WebAssembly custom (di-commit)
```
