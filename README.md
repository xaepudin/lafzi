# Lafzi

Cari ayat Al-Qur'an lewat pelafalan bahasa Indonesia, tanpa harus bisa menulis huruf Arab. Ketik saja seperti yang terdengar (misalnya `allahu samad` atau `yabunayya`), atau tempel teks Arab langsung.

Versi web bisa langsung dicoba di <https://lafzi.pages.dev> dan tetap jalan offline setelah dibuka sekali.

<p align="center">
  <img src="docs/screenshots/home.png" alt="Beranda Lafzi" width="23%" />
  <img src="docs/screenshots/results.png" alt="Hasil pencarian Lafzi" width="23%" />
  <img src="docs/screenshots/detail.png" alt="Detail ayat Lafzi" width="23%" />
  <img src="docs/screenshots/share.png" alt="Bagikan gambar ayat" width="23%" />
</p>

## Yang bisa dilakukan

- Cari dengan ejaan Latin sesuai pelafalan Indonesia, teks Arab, atau suara (Android, iOS, macOS).
- Filter hasil langsung dari daftar: aktif/nonaktifkan pencocokan vokal, sembunyikan terjemahan, atau saring per surat kalau hasilnya banyak.
- Simpan riwayat pencarian terakhir secara lokal.
- Buka ayat lengkap dan geser ke ayat sebelum/sesudahnya, lengkap dengan pengaturan ukuran huruf Arab (`Kecil`, `Sedang`, `Besar`).
- Salin atau bagikan ayat langsung dari hasil pencarian maupun halaman detail, dalam bentuk teks atau gambar (pilihan tema Kertas, Zamrud, dan Gelap).
- Tema terang dan gelap mengikuti sistem.

## Cara pakai & unduh

- **Web:** buka <https://lafzi.pages.dev>. Semua pencarian jalan lokal di browser tanpa server.
- **Android:** unduh APK dari [Releases](https://github.com/xaepudin/lafzi/releases) (`arm64-v8a` untuk HP modern, `armeabi-v7a` untuk perangkat lama). ID paketnya beda dengan Lafzi Android asli, jadi bisa dipasang berbarengan.
- **iOS:** tersedia `Lafzi-*-unsigned.ipa` di Releases (perlu ditandatangani ulang lewat alat sideloading).
- **macOS:** tersedia `Lafzi-*.dmg` di Releases (belum dinotarisasi; izinkan dari System Settings > Privacy & Security saat pertama buka).

Kalau hasil pencarian kosong, coba ketuk **Coba tanpa huruf vokal** (misalnya supaya `munafiqun` juga menangkap `munafiqin`) atau periksa kembali apakah lafadznya memang dari Al-Qur'an, bukan hadits atau doa. Kalau hasilnya terlalu banyak, tambahkan satu-dua kata lagi atau saring lewat chip surat di atas daftar.

Pencarian suara di Android/iOS/macOS mengandalkan layanan speech sistem (beberapa perangkat butuh koneksi internet). Di web tombol suara dimatikan karena dukungan bahasa Arab di Web Speech API masih belum konsisten antarbrowser.

## Dokumentasi teknis

- [docs/architecture.md](docs/architecture.md): cara kerja indeks, mesin pencari, performa UI/backend, dan mode offline web.
- [docs/development.md](docs/development.md): setup lokal, perintah build, struktur proyek, dan pengujian.
- [docs/deployment.md](docs/deployment.md): deploy Cloudflare Pages dan workflow rilis GitHub Actions.
- [docs/licensing.md](docs/licensing.md): rincian lisensi GPL-3.0, atribusi, dan status aset bawaan.

## Kredit & lisensi

Proyek ini adalah port Flutter dari [Lafzi Android](https://github.com/lafzi/lafzi-android) (Copyright © 2017-2019 proyek Lafzi dan kontributornya, termasuk Alfat Saputra Harun dan Muhammad Abrari), yang berawal dari penelitian skripsi di Departemen Ilmu Komputer IPB. Database dan indeksnya dibangun dengan [lafzi-indexer](https://github.com/lafzi/lafzi-indexer) memakai teks Al-Qur'an dari [Tanzil](https://tanzil.net).

Dilisensikan di bawah **GNU General Public License v3.0** ([LICENSE](LICENSE)). Detail perubahan dan catatan aset ada di [NOTICE](NOTICE) dan [docs/licensing.md](docs/licensing.md).
