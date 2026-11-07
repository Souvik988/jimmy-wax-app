# JIMMY WAX App

Flutter shopping app for JIMMY WAX leather care, with product discovery, a cart,
checkout, customer accounts, reviews, and order tracking.

![JIMMY WAX mobile home screen](docs/qa/blue-studio-light-home-360dp.png)

The screenshot is an existing development capture. Product content and store
availability depend on the connected commerce API.

## Related projects

- [Commerce backend](https://github.com/Souvik988/jimmy-wax-backend)
- [Operator dashboard](https://github.com/Souvik988/jimmy-wax-dashboard)

## Run locally

Use Flutter **3.41.6** (Dart 3.11.4) and the Android or iOS platform toolchain.
iOS builds require macOS and Xcode.

```sh
flutter pub get
flutter run --dart-define=APP_ENV=development --dart-define=API_ORIGIN=http://10.0.2.2:8080
```

Start the backend separately. `10.0.2.2` connects an Android emulator to its host;
use your computer's LAN address for a physical phone, or `http://localhost:8080`
for local web development. The device must be able to reach the API.

For a debug-only interface preview without a backend:

```sh
flutter run --dart-define=ENABLE_PREVIEW_CATALOG=true
```

On Windows, if the checkout path contains `&`, use `./tool/flutter.ps1` in place
of `flutter`. The helper uses `FLUTTER_HOME`, Flutter on `PATH`, or the local
fallback `C:\Tools\flutter`. A checkout path without special characters is
recommended for other contributors.

## Configuration

Public build settings can be provided through `--dart-define` or a locally
created, git-ignored `.env.local.json` with `--dart-define-from-file`.

| Setting | Purpose |
| --- | --- |
| `APP_ENV` | `development`, `staging`, or `production` |
| `API_ORIGIN` | Commerce API origin; HTTPS is required in release builds |
| `OLA_MAPS_API_KEY` | Optional client map key for delivery location lookup |
| `ENABLE_PREVIEW_CATALOG` | Sample catalogue for non-production debug builds only |
| `EXPERIENCE_PREVIEW_TOKEN` | Short-lived dashboard preview token for debug builds only; keep it local |

Network access is required for live catalogue, account, checkout, media and order
operations. Map lookup uses Ola Maps when configured. Never include server keys,
signing keys, or real preview tokens in source control. Production builds reject
preview data and show a configuration screen when the API origin is missing.

## Checks

```sh
dart run tool/contract_check.dart
flutter analyze
flutter test --concurrency=2
```

Tests under `test/live/` skip unless `LIVE_API_ORIGIN` is supplied and a local
backend is running. GitHub Actions also builds a debug Android APK.

## Project structure

- `lib/`: Flutter app, commerce repositories, experience rendering and UI.
- `assets/runtime/` and `assets/fonts/`: bundled app images and font files.
- `android/`, `ios/`, `web/`: platform runners.
- `contracts/` and `contract.lock.json`: pinned API schema and checksum.
- `test/`: unit, widget and optional live-backend tests.
- `docs/`: architecture, design, integration and release notes. Older notes may
  refer to the original developer's local workspace.
- `supabase/`: historical schema, retained for reference; the current app uses
  the separate commerce API.

## Distribution

This repository hosts source code. It does not deploy the commerce backend or
publish an app-store release. No GitHub Pages storefront is configured: a working
release needs the live commerce API and its public HTTPS origin. Android upload
signing and iOS provisioning must be supplied by the owner; see
[release readiness](docs/PRODUCTION_READINESS.md).

No project-wide reuse license has been granted. Bundled Libre Baskerville has its
own [SIL Open Font License](assets/fonts/LibreBaskerville-OFL.txt).
