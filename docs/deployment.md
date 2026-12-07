# Deployment & Rilis

Versi web dideploy ke Cloudflare Pages, sedangkan artefak Android, iOS, dan macOS dibangun lewat GitHub Actions.

## Cloudflare Pages

- Proyek: `lafzi` (<https://lafzi.pages.dev>)
- Production branch: `main`
- Build command: `flutter build web --release --no-web-resources-cdn`
- Output directory: `build/web`

Catatan konfigurasi di dashboard Cloudflare Pages:

- Pastikan **Production branch** tetap `main`; kalau bukan, `wrangler pages deploy` hanya membuat preview deployment.
- Atur **Not Found handling** ke `404-page` (memakai `web/404.html`) supaya URL tak dikenal tidak mengembalikan `index.html` dengan status 200.
- Flag `--no-web-resources-cdn` wajib dipertahankan agar CanvasKit dan font disajikan dari origin sendiri dan bisa di-cache oleh `web/sw.js`.
- Cloudflare Pages sudah otomatis mengirim `.wasm` dengan tipe `application/wasm`.

Kalau perlu deploy manual dari lokal:

```bash
flutter build web --release --no-web-resources-cdn
npx wrangler pages deploy build/web --project-name lafzi
```

## GitHub Actions

Semua workflow memakai Flutter 3.47.7:

- `.github/workflows/ci.yml` (push ke `main`, pull request): menjalankan `flutter analyze` dan `flutter test`.
- `.github/workflows/web.yml` (push ke `main` yang menyentuh `lib/`, `web/`, `assets/`, `pubspec.*`): analyze, test, build web, lalu deploy ke Cloudflare Pages.
- `.github/workflows/release.yml` (tag `v*` atau `workflow_dispatch`): membangun APK per-ABI, AAB, DMG macOS, dan IPA iOS unsigned; kalau dipicu oleh tag, otomatis menerbitkan GitHub Release.

## Secret yang dibutuhkan

Wajib untuk deploy web:

- `CLOUDFLARE_API_TOKEN` (izin `Account -> Cloudflare Pages -> Edit`)
- `CLOUDFLARE_ACCOUNT_ID` (bisa dicek lewat dashboard Cloudflare atau `npx wrangler whoami`)

Opsional untuk menandatangani APK/AAB release (tanpa ini build memakai debug key dan tidak bisa diunggah ke Play Store):

- `ANDROID_KEYSTORE_BASE64` (`base64 -i upload-keystore.jks | pbcopy`)
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

Membuat upload keystore baru (simpan di luar repositori):

```bash
keytool -genkeypair -v -keystore upload-keystore.jks \
  -keyalg RSA -keysize 4096 -validity 10000 -alias upload
```

JDK modern membuat keystore PKCS12, jadi `keyPassword` dan `storePassword` harus sama.

## Cara merilis versi baru

Naikkan `version` di `pubspec.yaml` (misalnya `2.2.3+20`), commit ke `main`, lalu dorong tag:

```bash
git tag v2.2.3
git push origin main --tags
```

Hanya push tag `v*` yang membuat GitHub Release otomatis. Menjalankan workflow secara manual dari tab Actions hanya mengunggah artefak sebagai zip build.

Berkas yang diterbitkan di setiap release:

- `lafzi-<versi>-arm64-v8a.apk` (Android modern 64-bit)
- `lafzi-<versi>-armeabi-v7a.apk` (Android lama 32-bit)
- `lafzi-<versi>-x86_64.apk` (emulator)
- `lafzi-<versi>.aab` (Play Store)
- `Lafzi-<versi>.dmg` (macOS, ad-hoc signed dan belum dinotarisasi)
- `Lafzi-<versi>-unsigned.ipa` (iOS unsigned, perlu ditandatangani ulang saat sideload)

Job `publish` menunggu ketiga job build selesai; kalau salah satu gagal, release tidak dibuat.
