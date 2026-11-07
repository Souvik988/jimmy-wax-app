# Flutter next action (resume checkpoint)

**Completed:** F0; F1 contract artefacts; first slice of F2 (money, domain, config, Android permission).
**Last verification:** analyze 11 info / 0 errors; 25 tests pass (2026-10-02).
**Blocked on owner/backend:** gateway choice, bundle IDs, fonts permission, tax/returns policy, backend implementation of the contract (see `FLUTTER_OWNER_INPUTS.md`).

## Resume commands
```
./tool/flutter.ps1 analyze --no-pub
./tool/flutter.ps1 test --no-pub
npx @redocly/cli lint contracts/api/openapi.yaml
```
(The real folder name contains `&`; plain `flutter test` fails there.)

## Next executable steps (in order)
1. Hand `contracts/api/*` + `FLUTTER_BACKEND_HANDOFF.md` to the backend session.
2. F2: add `flutter_riverpod`, `go_router`, `dio` (verify stable versions, commit lockfile); create `app/` composition root; replace `ValueNotifier` cart with a Riverpod `CartController` over variant-ID `CartLine`s; key wishlist/reviews by product ID; drop forced splash delay (pending owner OK).
3. F2: extract `main.dart` features (home, catalog, product, cart, checkout, orders, account) into `lib/features/*` without visual change; keep widget tests green after each extraction.
4. F1 remainder: typed DTOs + Dio client from the contract; contract-aligned fixture repository (non-production only); schema-validation test against `examples/`.
5. F3: paginated catalog/search with debounce+cancellation; guest cart persistence; merge on sign-in via `/cart/merge`.
6. F4: quote -> submit (idempotency key persisted) -> payment attempt recovery; COD flow; order history with snapshots.

## Do not
Enable checkout, change stock/prices, dual-write cart/order/inventory, or put secrets in `--dart-define`.

## Device verification commands
```
./tool/build_mirror.ps1 build apk --debug --dart-define=ENABLE_PREVIEW_CATALOG=true   # stop the emulator first (7 GB host)
$sdk="$env:LOCALAPPDATA\Android\Sdk"; & "$sdk\emulator\emulator.exe" -avd jw_pixel -no-snapshot-save -no-audio -gpu swiftshader_indirect
& "$sdk\platform-tools\adb.exe" install -r C:\jw_build\build\app\outputs\flutter-apk\app-debug.apk
```
