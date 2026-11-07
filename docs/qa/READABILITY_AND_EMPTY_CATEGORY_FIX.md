# Readability and empty-category follow-up — 5 October 2026

The customer reported small fonts and a missing mascot face after selecting Sponges. The empty-category source artwork is portrait, but its previous centre crop used a wide fixed-height viewport. That crop removed the head and displayed baked artwork copy followed by a second native heading.

## Changes

- Shared type roles are now 14 / 16 / 18 / 20 / 22 / 26 / 34 sp. Body copy and account/settings labels use 18 sp; product names and category controls use 16 sp; secondary metadata uses 14 sp.
- Settings rows have explicit title/subtitle styles and 12 dp minimum vertical padding. The customer's Android text-size preference is respected.
- Category chips derive their height from scaled text. Home shortcuts allow horizontal scrolling when their complete labels need more room.
- Empty categories use a top-aligned, 1.45:1 viewport over the existing approved photograph. It includes the mascot's entire face and excludes the embedded artwork heading. Heading, description and recovery button are native Flutter elements.
- Sponges, Gift Packs and Travel Care share this fix. No nonexistent products were added. Browse All Products clears category, query and filters through the existing catalog state.
- Product prices and MRP have distinct lines with reserved space, preventing cramped price wraps as text grows.
- Remaining 12 sp application captions now use the shared 14 sp role.
- Checkout progress labels share the available width. In compact landscape layouts the cart availability notice scrolls with the summary instead of competing with the pinned action.

## Regression coverage

`category_empty_readability_test.dart` calculates the painted source region at 360, 390 and 430 logical pixels with normal and 200% text, verifies the full face region is included and the baked heading excluded, and exercises the catalog recovery callback.

Existing tests cover 18 shopping/account screens at 200% text in portrait and landscape, catalog filtering, cart/wishlist, checkout, delivery-area editing and settings navigation. Journey tests now scroll to targets before tapping when enlarged typography moves them below the viewport.

Full suite: **106 passed, 1 existing test skipped**. Analyzer: **0 errors, 0 warnings**, with 7 existing informational brace-style findings in API client/repository tests. Logs: `readability-full-tests.log`, `readability-analyze.log` and `readability-android-build.log`.

Final toolbar follow-up: all **21 relevant regression tests passed** after grouping Filter and Sort next to the flexible category summary. At enlarged text the complete controls move below the summary together. Log: `readability-toolbar-tests.log`.

## Android emulator verification

- Installed and ran the profile APK on local Android 16 emulator `jw_pixel`.
- At physical density 420 (approximately 411 logical pixels), reviewed larger Home shortcuts, category metadata, empty-category face crop and account rows.
- Selected Sponges, Gift Packs and Travel Care: each remains empty according to the catalog and uses the corrected mascot artwork.
- Browse All Products returned to all four preview products.
- Reviewed account/settings and Notifications with Android font scale 2.0. Labels wrapped and switches remained accessible.
- Restored the customer's original density override 320 and font scale 1.0. Checked the final toolbar at this display setting and left the app on Sponges with the complete face and recovery action visible.
- No browser was used.

Screenshots: `native-readable-sponges.png`, `native-readable-settings.png`, `native-readable-settings-large-text.png`.

## Review APK

`build/app/outputs/flutter-apk/jimmy-wax-readable-ui.apk` is the final installed development preview. Existing local configuration, including Ola settings, is retained; `ENABLE_PREVIEW_CATALOG=true` is explicit. Live backend, SMS, payments and Ola service responses were not certified by this visual follow-up.

SHA-256: `B30479E6D201FE1DA1D1C57224F614616A893D3CF2BB6EFA868DCA6AD06D48B5`.
