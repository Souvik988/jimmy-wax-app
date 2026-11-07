# Flutter baseline (F0) - audited 2026-10-02

Evidence stronger than historical QA notes: code read, analyzer and tests run in this session.
A source snapshot (no git repository exists) was taken to `C:\Users\MSI\OneDrive\Desktop\jimmy-wax-app-snapshot-20261002` before any change (PNGs and build output excluded).

## Toolchain and checks (before changes)
| Check | Result |
| --- | --- |
| Flutter | 3.41.6 stable, Dart ^3.11.4 |
| `flutter analyze --no-pub` | 11 info issues (`curly_braces_in_flow_control_structures` x8, `use_build_context_synchronously` x3), no errors/warnings |
| `flutter test --no-pub` | **Fails to run from the real path**: `Building native assets failed` because the folder name contains `&` (`jimmy&wax_app`) and breaks the cmd.exe build hook. From a junction without `&` all 9 widget tests pass. |
| Native builds | Not run in F0 (no device/signing yet). |

**Repair:** `tool/flutter.ps1` runs flutter commands through a junction (`C:\Users\MSI\jw_app`). Longer term, rename the folder (owner decision, listed in OWNER_INPUTS).

## Implemented (verified by tests/code)
- Premium dark UI: splash, home hero carousel, categories, catalog (filter/sort/price sheet), product detail (gallery, zoom, reviews, FBT), cart, address/payment/review checkout stages, order success, orders, tracking screen, wishlist, search, account, addresses, notification prefs, help, about, care guide.
- Supabase adapter (`SupabaseStoreRepository`): auth, catalog, settings, cart/wishlist replace, addresses, order insert (COD), reviews with private photo bucket.
- Explicit preview fixtures via `ENABLE_PREVIEW_CATALOG`; production shows a configuration screen instead of sample data.
- Seed: zero stock, `checkout_enabled=false` (protection preserved, untouched).

## Incomplete / defective (prioritised repair list)
1. **Money truncation** - rupee `int` prices, `~/ 100` in adapter. *Fixed in this session* (`Money`, paise end to end).
2. **Android release can't reach the network** - `INTERNET` permission missing from the main manifest. *Fixed.*
3. Cart is `List<Product>` with quantity by repetition; keyed by name. Needs variant-ID lines + versions (domain model + merge added; UI migration pending).
4. Wishlist/reviews keyed by `product.name`. Pending.
5. Only `latestOrder` is loaded; order lines rebuilt from today's catalog (breaks immutability). Needs snapshot API.
6. `placeOrder` first calls `replaceCart` (delete + insert) then inserts the order - race-prone and not idempotent. No quote, no payment states, no idempotency key.
7. `lib/main.dart` 5,228 lines mixing widgets, navigation, global mutable `products`, `ValueNotifier` state. Needs feature-first extraction, Riverpod, go_router.
8. Catalog fetch loads everything (no pagination); search is client-side.
9. Artificial 1450 ms splash timer after load (violates "no artificial splash delay"); splash is approved art, so keep the screen but drop the forced delay in F2 (owner OK requested).
10. Fonts: `fontFamily: 'Georgia'` is not bundled (platform-dependent rendering). Licensed font files are required (OWNER_INPUTS).
11. Native identity: `com.example.jimmy_wax_app` / `com.example.jimmyWaxApp`, release signed with debug keys, iOS bundle name `jimmy_wax_app`. Label/display name fixed to "JIMMY WAX"; IDs and signing need owner values.
12. Coupons are a setup sheet only; no payment gateway; push not wired; invoices/returns/reorder missing.
13. Tests cover happy paths with a fake repository; no contract, resilience, accessibility or golden coverage yet.
14. Stale docs: `VISUAL_QA.md` describes an in-session order record (pre-Supabase); `LOCAL_BACKEND.md` is current for Supabase.
15. Project root contains ~30 QA screenshots (`*.png`); they are not shipped (assets are explicit directories) but should move under `docs/qa/` (cosmetic).

## Assets
`assets/runtime` 5.2 MB (shipped), `assets/master` 36 MB (originals, not bundled). Rejected candidates are outside production directories.

## Risks
- No git history: rollback depends on the snapshot. Initialise git when the owner agrees.
- Production correctness of checkout depends on the backend session delivering the contract implementation.
