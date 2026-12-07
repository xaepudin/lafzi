# Lafzi

Port Flutter dari [Lafzi Android](https://github.com/lafzi/lafzi-android) buat nyari ayat Al-Qur'an lewat pelafalan bahasa Indonesia (mis. `allahu samad`, `yabunayya`) atau teks Arab langsung — jalan di Android, iOS, macOS, dan web.

Coba langsung di browser: **<https://lafzi.pages.dev>** (bisa jalan offline setelah dibuka sekali).

<p align="center">
  <img src="docs/screenshots/home.png" alt="Beranda" width="23%" />
  <img src="docs/screenshots/results.png" alt="Hasil pencarian" width="23%" />
  <img src="docs/screenshots/detail.png" alt="Detail ayat" width="23%" />
  <img src="docs/screenshots/share.png" alt="Bagikan gambar ayat" width="23%" />
</p>

## Pasang / Unduh

- **Web:** buka <https://lafzi.pages.dev>. Semua pencarian diproses lokal di browser pakai SQLite WebAssembly.
- **Android:** ambil APK di [Releases](https://github.com/xaepudin/lafzi/releases) (`arm64-v8a` buat HP modern, `armeabi-v7a` buat HP lama). Package ID-nya beda dari Lafzi Android lama, jadi bisa dipasang bareng.
- **iOS & macOS:** tersedia `.ipa` (unsigned, perlu sideload/resign) dan `.dmg` (belum dinotarisasi) di [Releases](https://github.com/xaepudin/lafzi/releases).

## Jalanin lokal

```bash
flutter pub get
flutter run
flutter test
```

Detail build, arsitektur, deploy, dan catatan lisensi ada di folder `docs/`:

- [docs/architecture.md](docs/architecture.md) — alur pencarian, struktur SQLite, keputusan performa & offline web
- [docs/development.md](docs/development.md) — perintah build, tes, dan hal-hal yang sering bikin nyangkut
- [docs/deployment.md](docs/deployment.md) — Cloudflare Pages & GitHub Actions release
- [docs/licensing.md](docs/licensing.md) — GPL-3.0, atribusi, dan catatan font `me_quran.ttf`

## Kredit & Lisensi

Port ini turunan dari [Lafzi Android](https://github.com/lafzi/lafzi-android) (Copyright © 2017–2019 proyek Lafzi, Alfat Saputra Harun, Muhammad Abrari, dkk.), berawal dari penelitian skripsi Ilmu Komputer IPB. Database dibangun dengan [lafzi-indexer](https://github.com/lafzi/lafzi-indexer) dari teks Al-Qur'an [Tanzil](https://tanzil.net).

Lisensi: **GPL-3.0** ([LICENSE](LICENSE) · [NOTICE](NOTICE)).
