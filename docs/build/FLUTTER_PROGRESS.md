# Flutter progress

| Phase | Status | Evidence |
| --- | --- | --- |
| F0 Audit | **Done** | `FLUTTER_BASELINE.md`; analyzer 11 info; tests 9/9 via junction (real path fails: `&`); snapshot taken. Screenshots: existing QA PNGs in project root (not re-captured this session). |
| F1 Contract | **Partly done** | `contracts/api/` v0.1.0-draft lint-valid, 14 examples, decisions, changelog, hash; `ApiFailure` model + tests. *Remaining:* generated/validated typed Dart client, contract-aligned fixture adapter, contract checks in CI. |
| F2 Structure | **Started** | Money/paise repair across UI+adapters; `CartLine` + merge; checkout state machine; `AppConfig`; Android INTERNET + labels. *Remaining:* Riverpod, go_router, Dio, Drift, `main.dart` extraction, variant-ID cart/wishlist/review UI, order snapshots. |
| F3-F7 | Not started | - |

## Verification log
- 2026-10-02 `flutter analyze --no-pub`: 11 info (all pre-existing), 0 errors.
- 2026-10-02 `flutter test --no-pub` (via `tool/flutter.ps1`): **25 passed** (9 original widget + 16 new unit).
- Redocly lint of `openapi.yaml`: valid, 12 warnings.
- No device, release build, payment sandbox, or backend run yet.

## Changed files
New: `lib/core/money/money.dart`, `lib/core/domain/{cart,checkout_state}.dart`, `lib/core/errors/api_failure.dart`, `lib/app/config/app_config.dart`, `test/core/{money,domain}_test.dart`, `tool/flutter.ps1`, `contracts/api/*`, `docs/build/*`.
Modified: `lib/main.dart` (Money call sites, AppConfig), `lib/core/data/{catalog,store_repository,preview_store_repository}.dart`, `lib/features/product_details/product_detail_sections.dart`, `test/support/fake_store_repository.dart`, `android/app/src/main/AndroidManifest.xml`, `ios/Runner/Info.plist`.

## Android emulator verification (2026-10-02)
- Emulator: AVD `jw_pixel` (Pixel 6 profile, Android 16 / API 36, google_apis_playstore x86_64, 2 GB RAM, software GPU). Host: 7.4 GB RAM, WHPX acceleration.
- `flutter build apk --debug --dart-define=ENABLE_PREVIEW_CATALOG=true` succeeded (188 s) from the clean-path mirror (`tool/build_mirror.ps1`).
- Installed as `com.example.jimmy_wax_app` and launched: home renders (hero carousel, category circles, best sellers, bottom navigation). Screenshot: `docs/qa/emulator_home_01.png`.
- Not verified: purchase journeys on device, TalkBack, release/profile performance (the emulator is software-rendered and starved of memory on this host, so its frame timings are NOT valid performance evidence; a physical midrange device is still required).
- Findings: native Gradle builds also fail from the `&` path (not only `flutter test`); use `tool/build_mirror.ps1`. Building while the emulator runs exhausts memory on this host, so stop the emulator first.
