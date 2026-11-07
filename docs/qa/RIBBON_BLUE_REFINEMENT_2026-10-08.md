# Jimmy Wax metallic ribbon blue refinement — 8 October 2026

## Result

The existing brown/black UI canvas is replaced by a navy/cobalt material based on the owner's DSC06311 ribbon photograph. Native gradients create broad reflected light. Cards, sheets, navigation, profile, testimonials and mascot lower-screen fades share the blue palette. Existing photography, layouts, typography, routes, cart/data architecture and interaction motion remain in place.

The original photograph is preserved at `docs/design/references/jimmy_wax_metallic_blue_ribbon.jpg`. Sampling, selected tokens and contrast calculations are recorded in `RIBBON_BLUE_PALETTE_2026-10-08.md`.

## Implementation

- `lib/core/theme/app_backdrop.dart`: static native gradients, isolated by a RepaintBoundary; no repeating raster wallpaper or continuously running animation. Decorative layers ignore pointer events and accessibility semantics.
- `app_colors.dart`: deep ribbon ink, visibly blue canvas/surface tiers, cool pearl secondary text; green/red status hues lifted for contrast.
- `app_surface.dart`: one diagonal 9% blue reflection replaces the earlier white highlight; consistent blue edges and contact shadows.
- `app_theme.dart`: shared Material surface, sheet, dialog and navigation roles. Gold actions and cream inputs keep dark navy ink.
- `main.dart`: both normal app and backend configuration fallback use the backdrop; tracking StatusPill text changes to champagne for its translucent gold fill.
- Testimonials use the shared surface decoration; location sheet and network-image fallback use theme roles. Original warm photos and photographic shading retain their pixels.
- Mascot scenes fade to opaque blue below their original artwork, including tall viewports. The approved splash photograph and gold line animation remain; its native loading/error canvas now uses blue.
- Android light/dark launch resources consistently use `jw_ribbon_navy`, including drawable-v21 and Android 12+ system splash resources.

## Verification

- Full Flutter suite: **123 passed, 1 skipped** (`ribbon-blue-tests.log`). The skipped live-backend test requires `LIVE_API_ORIGIN`.
- Final color, Home and journey checks: **15 passed** (`ribbon-blue-final-ui-tests.log`).
- Final analyzer: **0 errors, 0 warnings**, 8 informational brace-style lints remain (`ribbon-blue-final-analyze.log`).
- Android profile APK build: successful (`ribbon-blue-apk-build.log`).
- Shared text/status colors meet 4.5:1 on the actual surface gradients and conservative canvas composites. Minimum calculated ratio is **4.659530:1**. Tracking pill champagne text exceeds 5.4:1 on its brightest tested tinted fill. These checks cover the specified native roles, rather than claiming complete application-wide accessibility compliance.

## Android emulator review

Android 16, `jw_pixel` / `emulator-5554`, 1080 × 2400 pixels, density 420 (approximately 411 dp wide), font scale 1.0 and 2.0. The browser was not used for application QA.

Reviewed Home, native catalog cards, Categories hero, filter sheet, product-detail content, testimonial cards/care ritual, empty Cart, empty Orders, Profile, mobile sign-in, OTP and the location sheet. The preview phone/code were accepted and the signed-in scene was reached. At 200% text the catalog retains its existing single-column layout, filter/sort controls remain accessible, the Add action remains reachable by scrolling and the navigation uses its existing “Shop” label.

Screenshots:

- `ribbon-blue-home.png`
- `ribbon-blue-categories.png`
- `ribbon-blue-products.png`
- `ribbon-blue-filter-sheet.png`
- `ribbon-blue-product-detail.png`
- `ribbon-blue-testimonials.png`
- `ribbon-blue-cart.png`
- `ribbon-blue-orders.png`
- `ribbon-blue-profile.png`
- `ribbon-blue-sign-in.png`
- `ribbon-blue-otp.png`
- `ribbon-blue-location-sheet.png`
- `ribbon-blue-home-text-200.png`
- `ribbon-blue-catalog-text-200.png`

Some initial captures preceded the post-navigation frame; the Categories and filter-sheet evidence was recaptured after reading the current UI hierarchy. The product-detail capture shows Black Shoe Care content; no claim is made that this image proves a particular catalog-card navigation path. Existing widget journey tests validate navigation and cart behavior.

Captured process log (`ribbon-blue-android.log`) contains no matched fatal exception, unhandled exception or reported RenderFlex overflow. Screenshot review and Flutter tests provide the layout checks; profile-mode logs alone do not prove that all layouts are error-free.

The emulator's original density override **320** and font scale **1.0** were restored after review. No live purchase, real SMS or GPS permission flow was executed for this palette refinement.

## Delivered build

`build/app/outputs/flutter-apk/jimmy-wax-metallic-blue.apk`

- Size: **108,665,995 bytes**.
- SHA-256: `3A794441666D05204F7A2364DA4B056B6A04C40EA0A7D777C9036F87192F02F6`.
- Package: `com.example.jimmy_wax_app`.
- This is a **profile/demo APK** with the development preview catalog and four fixture products. It is not a verified live-store release.
- Demo phone: **+91 9800000001**. Demo OTP: **123456**. No real SMS is sent.
- Installation instructions are alongside the APK in `START-DEMO.txt`.

Earlier APKs and approved assets were preserved. No product imagery was regenerated for this change.
