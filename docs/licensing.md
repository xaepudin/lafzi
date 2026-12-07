# Licensing & Attribution

> **Before public / store redistribution:** `assets/fonts/me_quran.ttf` ("Me Quran", © 2005 Meor Ridzuan) is licensed *"Free for non commercial use"*, which is **not GPL-3.0 compatible**. Replace it with an OFL-licensed Arabic font (e.g., Amiri, Scheherazade New, or KFGQPC Uthmanic Hafs) before strict GPL-compliant public distribution.

## Project License

This repository is licensed under **GNU General Public License v3.0 (GPL-3.0)** — see [`LICENSE`](../LICENSE) and [`NOTICE`](../NOTICE).

Anyone receiving compiled binaries (APK, AAB, IPA, DMG, or web build) must be given access to the corresponding source code at <https://github.com/xaepudin/lafzi> (shown in the in-app **Tentang Lafzi** screen and distribution pages). Derivative works must stay GPL-3.0.

## Upstream & Attribution

- **Upstream:** [Lafzi Android](https://github.com/lafzi/lafzi-android), Copyright © 2017–2019 the Lafzi project and contributors (including Alfat Saputra Harun and Muhammad Abrari), GPL-3.0. Originally based on undergraduate research at the Department of Computer Science, IPB University.
- **This port:** [xaepudin/lafzi](https://github.com/xaepudin/lafzi) (<https://lafzi.pages.dev>), Copyright © 2026 Asep Saepudin. Rewritten in Dart/Flutter with iOS, macOS, and WebAssembly web targets. This is not the original app, and the upstream authors are not responsible for changes here.

## Bundled Third-Party Assets

- `assets/databases/lafzi.sqlite` — built using [`lafzi/lafzi-indexer`](https://github.com/lafzi/lafzi-indexer) (README declares GPL-3.0, no standalone `LICENSE` file) from:
  - Uthmani Quran text from [tanzil.net](https://tanzil.net) (requires Tanzil attribution on redistribution).
  - Indonesian translation from `data/trans-indonesian.txt` in `lafzi-indexer` (matches Kemenag translation; the upstream file carries no explicit license header, so verify redistribution terms before commercial/store release).
- `assets/fonts/me_quran.ttf` — Me Quran font (see warning above).
- `assets/images/app_icon.png`, `assets/images/logo_lafzi_small.png` — logo artwork from Lafzi Android.
- `assets/images/github_mark.png` — GitHub Octocat trademark (GitHub, Inc.).
