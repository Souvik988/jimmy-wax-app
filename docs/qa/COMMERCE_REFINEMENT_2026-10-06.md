# Commerce UI refinement — 6 October 2026

Implemented against the existing Flutter architecture and supplied `jimmy_wax_codex_prompt.md`, screenshots and `prodoct` asset folder. Existing navigation, catalog repository, shared cart, wishlist and theme conventions remain in use.

## Changes

- Shared Add action now becomes a persistent animated minus/count/plus control. It matches product ID and variant ID, removes only that variant, returns to Add at zero, and disables plus at available stock. Cart listeners continue to handle existing authenticated persistence.
- Full catalog product images use containment in a stable 1.2:1 image stage. Card height remains derived from text scale and content; action transitions do not resize the card.
- Splash shows the full kit/bottle/cloth/shoes/brush composition above a dim blurred backdrop, preserving the native wordmark and restrained gold opening. The splash timer now starts after the first Flutter frame instead of consuming time during engine startup.
- Category header combines native editorial copy, full product composition and overlapping cream search field. All remains the initial category; search, category filters, sorting and real catalog counts remain functional.
- Discovery cards have one native rounded frame, dynamic native labels/counts and aligned arrows. New full supplied compositions replace four old shortcut images; native image-region crops exclude the baked poster outlines on Sponges and Travel Care.
- Warmer charcoal surfaces separate cards from the espresso canvas. Secondary text passes the tested 4.5:1 contrast threshold on supported card surfaces. System scaling and reduced-motion handling are retained.

## Verification

- Full Flutter test suite: **110 passed, 1 skipped**. The skipped test requires a running backend via `LIVE_API_ORIGIN`.
- Includes shared quantity consistency, decrement-to-zero, stock cap, unavailable product handling, stable card height, image containment, 48 dp controls, dynamic category counts, search/category combinations, sort/filter, shopping/account flows and responsive/200% text coverage.
- Static analysis: **no errors or warnings; 7 existing informational brace-style notices**.
- Profile APK build succeeded. Latest source built through `C:/jw_build` to avoid the Windows native-tool issue with `&` in the workspace path.
- Installed and visually inspected on local Android 16 `jw_pixel`, using native device tools and adb. No browser used.
- Native checks: Home shortcut imagery; All-selected category entry with four products; full product photo framing; Add -> 1 -> 2 -> 1 -> 0 and matching cart badge; discovery image/title/count/arrow alignment; category layout at approximately 411 dp; category controls reflow at Android 200% font scale.
- Recorded startup and inspected frame sequences. Full composition and native wordmark appear before Home. Cold engine and initial image loading are visibly slower on this emulator; this is not a physical-device startup or frame-rate benchmark.
- Restored emulator density override 320 and font scale 1.0, and left the latest app on Home.

## Evidence

- `native-commerce-home.png`
- `native-commerce-categories.png`
- `native-commerce-quantity.png`
- `native-commerce-discovery.png`
- `native-commerce-phone411.png`
- `native-commerce-large-text.png`
- `native-commerce-splash.png`
- `native-commerce-opening.mp4`
- `commerce-refinement-full-tests.log`
- `commerce-refinement-analyze.log`
- `commerce-refinement-build.log`

## APK and demo

`build/app/outputs/flutter-apk/jimmy-wax-commerce-refined.apk` — profile demo APK, 108,567,562 bytes.

SHA-256: `4712054ABB6C9322CF376CA9C87D3F54A7B7132245CF0544716C4BB139BE5A0A`

Demo phone **+91 9800000001**; fixture OTP **123456**. No real SMS. Guest browsing and cart are available. This build explicitly enables the development preview catalog; live payments, fulfillment, backend integration and production signing are not certified by this UI pass. `START-DEMO.txt` beside the APK includes installation and login notes.

Asset provenance and semantic mapping: `docs/DISCOVERY_ASSET_MAP_2026-10-06.md`.
