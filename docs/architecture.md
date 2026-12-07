# Architecture

Lafzi ships a read-only ~15 MB SQLite database (`assets/databases/lafzi.sqlite`) built by [`lafzi-indexer`](https://github.com/lafzi/lafzi-indexer). There is no backend server; every search runs locally on device or in browser memory.

## Search Pipeline

```
Latin query
  │
  ▼
QueryNormalizer ──► TrigramExtractor
                          │
                          ▼
              AyatRepository.getIndexPosts()
              ├─ LRU cache hit (300 terms/index)
              └─ cache miss: single SQL `WHERE term IN (...)`
                 └─ JSON decode (background isolate via compute() if ≥ 16 KB on native)
                          │
                          ▼
              Accumulate matchedTrigramsCount per ayat
                          │
                          ▼
              Threshold filter (0.9 → 0.8 → 0.7)   ◄── drops ~95–99% of candidates
                          │
                          ▼
              LIS + reciprocalDiffAverage (survivors only)
                          │
                          ▼
              Batched `ayat_quran` lookup + HighlightUtil mapping
```

```
Arabic query
  │
  ▼
Strip bidi controls & reverse tokens (> 2 chars)
  │
  ▼
FTS4 `MATCH` on `quran_text` (offsets + matchinfo)
  │
  ▼
Batched `ayat_quran` lookup (`includeMapping: false`) + HighlightUtil
```

Latin search output (document order, scores, relevance percentages, and highlight ranges) is validated against the original Java/Android implementation in `test/search_engine_test.dart` and checked for parity between `sqflite` and `sqlite3` in `test/sqlite3_database_test.dart`.

## Database Schema

| Table | Rows | Purpose |
| --- | ---: | --- |
| `ayat_quran` | 6,236 | Surah metadata, Arabic text, Indonesian translation, muqathaat text, phonetic-to-Arabic mapping CSVs |
| `vocal_index` | 2,191 | Trigram → JSON posting map (`{ayatId: [pos...]}`) with vowels |
| `nonvocal_index` | 3,746 | Trigram → JSON posting map without vowels |
| `quran_text` (+ FTS4 shadow tables) | 6,236 | Reversed Arabic text for FTS4 prefix `MATCH` |

Both native (`SqfliteAyatDb`) and web (`Sqlite3AyatDb`) implement the small `AyatDb` read-only interface so SQL and result parsing stay shared.

## Key Design Decisions

### Why LIS scoring runs *after* threshold filtering
Common trigrams like `ALA` (67 KB JSON) or `AXA` (52 KB) match thousands of ayat. Earlier code computed `longestContiguousSubsequence` (copy + sort + scan) on every matched document before filtering by `matchedTrigramsCount`. Moving LIS after the `0.9 / 0.8 / 0.7` filter produces identical results while skipping ~95–99% of the sorting work.

### Why trigram lookups are batched, cached, and decoded off the UI isolate
Querying one trigram at a time caused 10–25 sequential platform-channel round-trips per search and re-decoded hot posting lists on every query. `AyatRepository.getIndexPosts()` fetches all missed terms in one `WHERE term IN (...)` query, keeps a 300-entry LRU cache per index (vocal / non-vocal), and offloads JSON batches ≥ 16 KB to `compute()` on native targets. `*_mapping_position` CSV strings are parsed in a single pass over code units instead of `split(',')`, and skipped entirely (`includeMapping: false`) on Arabic search and detail pages.

### Why Web loads SQLite into RAM in parallel instead of IndexedDB
Writing a 15 MB static database into IndexedDB on first load is slow and brittle across browsers. Instead, `database_service_web.dart` fetches `web/sqlite3.wasm` and `lafzi.sqlite` concurrently (`Future.wait`) and mounts the bytes into `InMemoryFileSystem`. Offline persistence is handled at the HTTP cache layer by `web/sw.js`.

### Why `web/sqlite3.wasm` is custom-built
The stock `sqlite3.wasm` from `package:sqlite3` enables FTS5 only, whereas `lafzi.sqlite` uses FTS4 (`quran_text`). `tool/build_sqlite3_wasm.sh` compiles SQLite with `SQLITE_ENABLE_FTS3` and `SQLITE_ENABLE_FTS4` (without `-flto` to avoid extra WASI imports).

### Why Android uses `RecognizerIntent` instead of `speech_to_text`
Many Samsung and Google Android devices omit Arabic from on-device `SpeechRecognizer` locale lists. Android therefore calls the system speech activity directly via `MethodChannel('com.xaepudin.lafzi/speech')` in `MainActivity.kt`, matching the original app. iOS and macOS use `speech_to_text` (picking the first supported `ar-*` locale), while Web hides voice search (`PlatformCapabilities.voiceSearch`) due to inconsistent Web Speech API Arabic support.

### Why we overrode Material 3's default splashes and page transitions
On Web (CanvasKit) and mid-range Android GPUs, two Material 3 defaults caused visible jank during taps and navigation:
- `InkSparkle.splashFactory` runs a custom GLSL turbulence shader on every tap → replaced with `InkRipple.splashFactory`.
- `ZoomPageTransitionsBuilder` animates opacity on both routes simultaneously, triggering full-screen `saveLayer` passes per frame → replaced with a pure-GPU slide transition (`_SlidePageTransitionsBuilder` on Android/desktop/web, `CupertinoPageTransitionsBuilder` on iOS/macOS).

Additional UI optimizations:
- `HomeScreen` only triggers `setState` when empty/non-empty or Arabic-font state flips (not on every keystroke/cursor move), drops `PopupMenuButton` in favor of direct AppBar icons, sets `ScrollCacheExtent.pixels(600)` on results, and avoids `Clip.antiAlias` on `AyatCard`.
- `AyatDetailScreen` takes the preloaded `AyatQuran` from search results for instant first-frame rendering and defers neighbor prefetching until the route transition completes.
- `OnboardingOverlay` cuts its spotlight using `PathFillType.evenOdd` inside a `RepaintBoundary` and repaints only the pulsing stroke via `CustomPainter(repaint:)` (zero `canvas.saveLayer`).
- `ShareService` offloads pure-Dart PNG→JPEG conversion to `compute()` on native targets; both search cards and detail pages open the same scrollable `showShareAyatSheet`.

### Offline Web Caching (`web/sw.js`)
Flutter's built-in service worker is disabled (`serviceWorkerSettings: null` in `web/flutter_bootstrap.js`) so `web/sw.js` owns the scope cleanly. `web/index.html` waits for the worker to control the page (4s fallback) so even the first visit populates the cache (~25 MB total: ~15 MB database + CanvasKit + app bundle). Cache invalidation checks `ETag` / `Last-Modified` via `HEAD` on `main.dart.js` and `lafzi.sqlite`.

### Local State
Persisted in `SharedPreferences`:
- `SettingsController`: vocal matching, translation visibility, similarity display, Arabic font size (`22`–`32`)
- `RecentSearchesStore`: last 6 queries (case-insensitive dedupe)
- `OnboardingStore`: first-run guide flag
