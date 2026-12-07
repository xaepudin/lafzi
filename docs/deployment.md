# Deployment & Releases

## CI / CD Workflows

All workflows live in `.github/workflows/` and pin Flutter `3.47.7`:

- `ci.yml` — runs `flutter analyze` and `flutter test` on PRs and pushes to `main`.
- `web.yml` — on pushes to `main` touching app/web/asset files, builds `flutter build web --release --no-web-resources-cdn` and deploys `build/web` to Cloudflare Pages (`lafzi` / <https://lafzi.pages.dev>).
- `release.yml` — on `v*` tags (or manual dispatch), builds split Android APKs, Android AAB, macOS DMG, and unsigned iOS IPA, then publishes a GitHub Release on tag pushes.

## Cloudflare Pages Setup

- Project name: `lafzi`
- Production branch: `main` (must stay `main`, otherwise `wrangler pages deploy` publishes a preview instead of updating `lafzi.pages.dev`)
- Not Found handling: `404-page` (serves `web/404.html` instead of returning `index.html` with HTTP 200)

Manual web deploy if needed:
```bash
flutter build web --release --no-web-resources-cdn
npx wrangler pages deploy build/web --project-name lafzi
```

## GitHub Secrets

Required for web deploy:
- `CLOUDFLARE_API_TOKEN` (`Account → Cloudflare Pages → Edit`)
- `CLOUDFLARE_ACCOUNT_ID`

Optional for signed Android releases (otherwise APKs/AAB use the debug key and cannot be uploaded to Play):
- `ANDROID_KEYSTORE_BASE64` (`base64 -i upload-keystore.jks | pbcopy`)
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

Generate a new PKCS12 upload keystore (store outside git; `keyPassword` must match `storePassword` on modern JDKs):
```bash
keytool -genkeypair -v -keystore upload-keystore.jks \
  -keyalg RSA -keysize 4096 -validity 10000 -alias upload
```

## Cutting a Release

Bump `version` in `pubspec.yaml`, commit to `main`, then push a tag:

```bash
git tag v2.2.3
git push origin main --tags
```

Published assets per release:
- `lafzi-<ver>-arm64-v8a.apk`, `lafzi-<ver>-armeabi-v7a.apk`, `lafzi-<ver>-x86_64.apk`, `lafzi-<ver>.aab`
- `Lafzi-<ver>.dmg` (ad-hoc signed, not notarized)
- `Lafzi-<ver>-unsigned.ipa` (requires re-signing via sideloading tools)

The `publish` job waits for all three platform jobs; if any fails, no GitHub Release is created.
