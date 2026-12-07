# Development

## Prerequisites

- Flutter 3.47+ (Dart 3.13+)
- Android SDK 36 & JDK 17+ (Android `minSdk = 24`)
- Xcode & CocoaPods (iOS / macOS)
- `cmake` and `binaryen` only if rebuilding `web/sqlite3.wasm`

## Common Commands

```bash
# Install dependencies & run
flutter pub get
flutter run
flutter run -d chrome

# Static analysis & tests (47 unit/widget tests)
flutter analyze
flutter test

# Integration test on a connected Android device/emulator
flutter test integration_test/app_test.dart -d <device-id>
```

## Building

### Android
```bash
flutter build apk --release --split-per-abi
flutter build apk --release --target-platform android-arm64   # quick single-ABI test build
flutter build appbundle --release
```

### iOS & macOS
```bash
flutter build ios --release --no-codesign
flutter build macos --release
```

### Web
```bash
flutter build web --release --no-web-resources-cdn
```

### Rebuilding `web/sqlite3.wasm`
`sqlite3` is pinned in `pubspec.yaml` to match the committed `web/sqlite3.wasm`. If you bump the package version, rebuild the wasm binary:
```bash
tool/build_sqlite3_wasm.sh
```

## Gotchas

- **Always pass `--no-web-resources-cdn` for web builds.** Without it, CanvasKit and fallback fonts load from Google's CDN, which `web/sw.js` cannot cache for offline use. (Any static server serving `build/web` must send `.wasm` as `application/wasm`; `--wasm` dry runs also pass if you want to test Skwasm.)
- **Host tests require system SQLite with FTS4.** `pubspec.yaml` sets `sqlite3: source: system` under `hooks.user_defines` because `sqflite_common_ffi`'s bundled SQLite is compiled without FTS4.
- **R8 shrinking is intentionally off (`shrink=false`).** Keeping `isMinifyEnabled = false` preserves Kotlin signatures used reflectively by Flutter plugin Pigeon registrars.
- **Release signing uses `android/key.properties` (gitignored).** Without it, release builds fall back to the debug key. Expected format:
  ```properties
  storeFile=/path/to/upload-keystore.jks
  storePassword=...
  keyAlias=upload
  keyPassword=...
  ```
- **App identity is intentionally distinct from Lafzi Android.** Bundle/application ID is `com.xaepudin.lafzi` (upstream is `org.lafzi.lafzi`) so both can be installed side by side. Changing it requires updating `android/app/build.gradle.kts`, `MainActivity.kt` (and its package path), `ios/Runner.xcodeproj/project.pbxproj`, `macos/Runner/Configs/AppInfo.xcconfig`, `macos/Runner.xcodeproj/project.pbxproj`, and `lib/search/speech_service.dart` (`com.xaepudin.lafzi/speech`).
- **Linux and Windows are not configured.** Both need FTS4-enabled `sqflite_common_ffi` setup, and Linux lacks `speech_to_text` support.
