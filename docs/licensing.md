# Lisensi & Atribusi

Lafzi dilisensikan di bawah **GNU General Public License v3.0 (GPL-3.0)**. Teks lengkap ada di [`LICENSE`](../LICENSE), dan rincian riwayat perubahan ada di [`NOTICE`](../NOTICE).

## Karya asal

Proyek ini adalah port Flutter dari **Lafzi Android** (<https://github.com/lafzi/lafzi-android>), Copyright (C) 2017-2019 proyek Lafzi dan para kontributornya, termasuk Alfat Saputra Harun dan Muhammad Abrari, di bawah lisensi GPL-3.0. Lafzi Android sendiri berawal dari penelitian skripsi di Departemen Ilmu Komputer, FMIPA IPB.

Aplikasi ini bukan aplikasi resmi dari proyek asal, dan penulis asli tidak bertanggung jawab atas perubahan yang dibuat di repositori ini.

## Karya turunan

- Repositori: <https://github.com/xaepudin/lafzi>
- Versi web: <https://lafzi.pages.dev>
- Hak cipta: Copyright (C) 2026 Asep Saepudin
- Ringkasan perubahan: penulisan ulang dari Java/Android ke Dart/Flutter, penambahan target iOS, macOS, dan web (SQLite WebAssembly), implementasi ulang mesin pencari dan pemeringkatan di Dart dengan pengujian kesetaraan terhadap referensi Java, serta antarmuka, pengaturan, pencarian suara iOS/macOS, dan fitur berbagi gambar baru.

## Kewajiban distribusi GPL-3.0

Siapa pun yang menerima biner aplikasi ini (APK, AAB, IPA, DMG, atau build web) berhak mendapatkan source code-nya. Sertakan tautan ke <https://github.com/xaepudin/lafzi> di deskripsi distribusi maupun di layar **Tentang Lafzi**. Karya turunan dari proyek ini juga harus tetap berada di bawah GPL-3.0.

## Data & aset bawaan

- `assets/databases/lafzi.sqlite`: dihasilkan oleh [`lafzi/lafzi-indexer`](https://github.com/lafzi/lafzi-indexer) (menyatakan GPL-3.0 di README-nya, tanpa berkas `LICENSE` terpisah) dari dua sumber:
  - Teks Al-Qur'an rasm Utsmani dari [tanzil.net](https://tanzil.net). Cantumkan atribusi Tanzil bila mendistribusikan ulang teksnya.
  - Terjemahan Indonesia dari `data/trans-indonesian.txt` di repositori yang sama (sesuai terjemahan Kemenag). Berkas asalnya tidak memuat keterangan lisensi, jadi pastikan ketentuan distribusinya sebelum rilis komersial atau toko aplikasi publik.
- `assets/fonts/me_quran.ttf`: font "Me Quran" oleh Meor Ridzuan (*"Typeface and data © 2005, Meor Ridzuan. Free for non commercial use."*). Lisensinya tidak kompatibel dengan GPL-3.0 dan membatasi penggunaan komersial; ganti dengan font berlisensi OFL (seperti Amiri, Scheherazade New, atau KFGQPC Uthmanic Hafs) sebelum distribusi publik yang ketat soal kepatuhan lisensi.
- `assets/images/app_icon.png`, `assets/images/logo_lafzi_small.png`: logo dan ikon dari Lafzi Android.
- `assets/images/github_mark.png`: logo Octocat milik GitHub, Inc.
