# Arsitektur

Gambaran singkat cara kerja Lafzi dari lapisan data sampai UI. Untuk setup lokal dan perintah build, lihat [development.md](development.md).

## Database & inisialisasi

Database `assets/databases/lafzi.sqlite` (~15 MB) dibangun lewat [`lafzi-indexer`](https://github.com/lafzi/lafzi-indexer) dari teks Al-Qur'an Tanzil dan terjemahan Indonesia. Semua akses SQL memakai antarmuka bersama `AyatDb`, jadi query dan parsing hasil sama di semua platform.

- **Native (`database_service_io.dart`):** saat pertama buka (atau saat `assetDatabaseVersion` naik), aset disalin ke direktori database aplikasi lalu dibuka read-only lewat `sqflite`. Setelah jalur database diverifikasi di `main()`, `initialize()` langsung membukanya tanpa mengecek ulang `needsInstall()`.
- **Web (`database_service_web.dart`):** `web/sqlite3.wasm` dan `lafzi.sqlite` diunduh secara paralel (`Future.wait`), lalu ditulis ke `InMemoryFileSystem` dan dibuka read-only lewat `package:sqlite3`. Tidak ada penyimpanan database ke IndexedDB; cache offline ditangani oleh service worker.

Tabel utama di `lafzi.sqlite`:

- `ayat_quran` (6.236 baris): surat, nomor ayat, teks Arab, terjemahan Indonesia, teks muqathaat, dan peta posisi fonetis (`vocal_mapping_position`, `nonvocal_mapping_position`).
- `vocal_index` (2.191 term) dan `nonvocal_index` (3.746 term): posting trigram dalam format JSON (`{ayatId: [posisi...]}`).
- `quran_text` (+ tabel bayangan FTS4 `content`, `segments`, `segdir`, `docsize`, `stat`): indeks teks Arab terbalik untuk pencarian FTS4.

## Pencarian Latin

Alur pencarian di `SearchEngine` dan `AyatRepository`:

1. `QueryNormalizer` menormalkan ejaan Latin Indonesia mengikuti urutan aturan versi Java asli.
2. `TrigramExtractor` memecah hasil normalisasi menjadi trigram beserta frekuensinya.
3. `AyatRepository.getIndexPosts` mengambil semua trigram yang belum ada di cache dalam satu query batch (`WHERE term IN (...)`), bukan query satu per satu.
4. Posting yang sudah di-decode (`Map<int, List<int>>`) disimpan di cache LRU (maksimal 300 term per indeks). Di platform native, batch JSON yang cukup besar (>= 16 KB) di-decode di background isolate lewat `compute()` supaya frame UI tidak macet.
5. Dokumen disaring lebih dulu berdasarkan `matchedTrigramsCount` pada ambang `0.9`, `0.8`, lalu `0.7`. Perhitungan `longestContiguousSubsequence`, `reciprocalDiffAverage`, dan skor akhir hanya dijalankan pada dokumen yang lolos penyaringan, bukan pada ribuan ayat lain yang kebetulan memuat trigram umum.
6. Baris ayat diambil dalam batch (`getAyatMap`), lalu `HighlightUtil` memetakan posisi fonetis ke indeks karakter Arab. Parsing CSV `*_mapping_position` dilakukan sekali jalan lewat code unit tanpa `split(',')`.

Hasil pencarian (urutan id, skor, persentase relevansi, dan rentang sorotan) diuji agar tetap identik dengan referensi Android/Java serta konsisten antara adapter `sqflite` dan `sqlite3`.

## Pencarian Arab

Pencarian teks Arab memakai `MATCH` prefix terbalik pada tabel FTS4 `quran_text`, lalu mengonversi `offsets()` menjadi rentang sorotan. Karena tidak butuh `mappingPositions`, pengambilan baris ayat memakai `includeMapping: false`.

Build `sqlite3.wasm` bawaan `package:sqlite3` hanya mengaktifkan FTS5, jadi repo ini menyertakan build custom dengan FTS3/FTS4 (lihat `tool/build_sqlite3_wasm.sh`).

## UI, navigasi, dan performa rendering

Beberapa keputusan utama untuk menjaga scrolling dan navigasi tetap mulus di Android maupun Web (CanvasKit):

- **Splash & transisi ringan (`app_theme.dart`):** memakai `InkRipple.splashFactory` alih-alih `InkSparkle` (menghindari fragment shader noise di tiap tap) dan transisi geser murni berbasis transform GPU (`_SlidePageTransitionsBuilder` / `CupertinoPageTransitionsBuilder`) alih-alih `ZoomPageTransitionsBuilder` yang memicu `saveLayer` opacity layar penuh di tiap frame.
- **Tata letak responsif (`reading_column.dart`):** layar utama, hasil, detail, pengaturan, bantuan, dan tentang dibatasi lebar maksimum 740 px di layar lebar (web/desktop) sambil tetap penuh di ponsel.
- **Minimalkan rebuild & clipping (`home_screen.dart`, `ayat_card.dart`, `highlighted_arabic_text.dart`):**
  - Listener input pencarian hanya memanggil `setState` saat status kosong/terisi atau kebutuhan font Arab berubah, bukan di setiap ketikan atau perpindahan kursor.
  - Navigasi utama tidak lagi memakai `PopupMenuButton`; ikon `Bantuan` dan `Pengaturan` dipasang langsung di AppBar, sedangkan tombol suara masuk ke dalam bilah pencarian bawah.
  - `AyatCard` memakai `Clip.none` dengan `InkWell.borderRadius`, `ListView.builder` memakai `ScrollCacheExtent.pixels(600)`, dan `HighlightedArabicText` langsung merender `Text` biasa saat tidak ada sorotan.
  - Rotasi otomatis `ExampleList` otomatis berhenti saat route tertutup (`TickerMode.valuesOf(context).enabled`).
- **Halaman detail tanpa jeda (`ayat_detail_screen.dart`):** menerima objek `AyatQuran` yang sudah ada dari hasil pencarian sehingga frame pertama langsung tampil tanpa query SQLite. Prefetch ayat sebelum/sesudah ditunda sampai animasi transisi selesai, kolom mapping tidak diambil (`includeMapping: false`), dan cache halaman dibatasi jaraknya dari ayat aktif.
- **Panduan awal (`onboarding_overlay.dart`):** lubang sorotan digambar dengan `PathFillType.evenOdd` di dalam `RepaintBoundary`, dan hanya garis tepi berdenyut yang digambar ulang lewat `CustomPainter(repaint:)` tanpa `canvas.saveLayer`.

Preferensi lokal disimpan lewat `SharedPreferences`: `SettingsController` (vokal, terjemahan, tingkat kesamaan, ukuran huruf Arab), `RecentSearchesStore` (maksimal 6 pencarian terakhir), dan `OnboardingStore`.

## Pencarian suara

- **Android:** memanggil `RecognizerIntent` sistem lewat method channel `com.xaepudin.lafzi/speech` di `MainActivity.kt`, karena banyak perangkat Samsung/Google tidak membuka locale Arab di `SpeechRecognizer` on-device.
- **iOS & macOS:** memakai `speech_to_text` dengan prioritas locale `ar-AE`, `ar-SA`, `ar-EG`, lalu `ar*` lain yang tersedia.
- **Web:** disembunyikan lewat `PlatformCapabilities.voiceSearch` karena dukungan locale Arab di Web Speech API belum merata.

Instance `SpeechService` dipakai ulang selama sesi `HomeScreen` agar plugin tidak perlu inisialisasi ulang setiap kali tombol mikrofon ditekan.

## Berbagi dan unduh gambar

Aksi `Bagikan` dari kartu hasil pencarian maupun halaman detail membuka sheet bersama (`showShareAyatSheet`) berisi pratinjau kartu yang bisa di-scroll, pilihan tema (`Kertas`, `Zamrud`, `Gelap`), dan sakelar terjemahan.

Widget `ShareImageCard` dirender off-screen lalu dikonversi ke JPEG oleh `ShareService`. Di platform native, decode PNG dan encode JPEG dijalankan di background isolate (`compute()`) supaya dialog loading tidak membeku. Di Android/iOS/web, berbagi memakai lembar share sistem/Web Share API, sedangkan unduh gambar memakai `file_saver` atau unduhan browser langsung.

## Mode offline (web)

`web/sw.js` menangani caching offline secara terpisah dari service worker bawaan Flutter (yang dimatikan lewat `serviceWorkerSettings: null` di `web/flutter_bootstrap.js`).

- Saat instalasi, service worker hanya menyimpan kerangka dasar (HTML, bootstrap, manifest, ikon). Berkas lain seperti CanvasKit, font, `sqlite3.wasm`, dan `lafzi.sqlite` disimpan otomatis saat halaman yang sudah dikendalikan memintanya.
- `web/index.html` menunggu service worker aktif sebelum memuat Flutter (dengan fallback 4 detik bila gagal), sehingga kunjungan pertama pun langsung mengisi cache.
- Pembaruan deploy dideteksi lewat header `ETag` / `Last-Modified` pada `main.dart.js` (untuk cache aplikasi) dan `lafzi.sqlite` (untuk cache database). Ukuran total cache sekitar 25 MB.
