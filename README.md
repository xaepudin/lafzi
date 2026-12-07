# Lafzi

Flutter port of [Lafzi Android](https://github.com/lafzi/lafzi-android) for searching Quranic verses by Indonesian phonetic pronunciation (e.g. `allahu samad`, `yabunayya`) or Arabic text — running on Android, iOS, macOS, and web.

Try it in your browser: **<https://lafzi.pages.dev>** (works offline after the first visit).

<p align="center">
  <img src="docs/screenshots/home.png" alt="Home screen" width="23%" />
  <img src="docs/screenshots/results.png" alt="Search results" width="23%" />
  <img src="docs/screenshots/detail.png" alt="Ayat detail" width="23%" />
  <img src="docs/screenshots/share.png" alt="Share image sheet" width="23%" />
</p>

## Download / Try

- **Web:** open <https://lafzi.pages.dev>. All searches run locally in the browser using SQLite WebAssembly.
- **Android:** grab an APK from [Releases](https://github.com/xaepudin/lafzi/releases) (`arm64-v8a` for modern phones, `armeabi-v7a` for older 32-bit devices). Uses a separate package ID (`com.xaepudin.lafzi`), so it can be installed alongside the original Lafzi Android app.
- **iOS & macOS:** unsigned `.ipa` (for sideloading/re-signing) and ad-hoc signed `.dmg` are available under [Releases](https://github.com/xaepudin/lafzi/releases).

## Run Locally

```bash
flutter pub get
flutter run
flutter test
```

Technical docs live in `docs/`:

- [docs/architecture.md](docs/architecture.md) — search pipeline, SQLite schema, performance decisions, offline web caching
- [docs/development.md](docs/development.md) — build commands, tests, and platform gotchas
- [docs/deployment.md](docs/deployment.md) — Cloudflare Pages & GitHub Actions release pipeline
- [docs/licensing.md](docs/licensing.md) — GPL-3.0 obligations, attributions, and `me_quran.ttf` note

## Credits & License

Derived from [Lafzi Android](https://github.com/lafzi/lafzi-android) (Copyright © 2017–2019 the Lafzi project, Alfat Saputra Harun, Muhammad Abrari, and contributors), originally based on undergraduate research at the Department of Computer Science, IPB University. The search database is built with [lafzi-indexer](https://github.com/lafzi/lafzi-indexer) using Quran text from [Tanzil](https://tanzil.net).

Licensed under **GPL-3.0** ([LICENSE](LICENSE) · [NOTICE](NOTICE)).
