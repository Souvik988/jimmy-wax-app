# Portrait splash and contextual motion — 6 October 2026

The requested changes retain the existing theme, navigation, repositories, cart, wishlist and catalog models.

## Implemented

- Portrait splash fills the phone screen with shoes on the left and a Twinkle Shine bottle on the right. Native branding and a drawing gold line play once. The 2.6-second opening begins after the decoded artwork's first painted frame; the splash owns its completion rather than racing a separate parent timer. Reduced motion completes after the artwork is ready without an imposed display delay. A native gradient fallback handles image errors.
- Original Browse by Category mascot artwork is restored at its full 1122:1402 aspect ratio. Search overlaps its lower edge without cutting off the face or body.
- Home shortcuts and Why Jimmy Wax benefit photographs use rounded-square viewports. Discovery cards use matching rectangular photo regions with native titles, dynamic product counts and arrows. Baked circular gold rings are no longer used by the shortcut or discovery components.
- Product and order cards reuse the existing one-time reveal and tactile press components. Category changes retain their short content fade. Tapping discovery cards or Shop All Products brings the resulting catalog into view.
- Order submission uses the real pending-request flag: a native parcel illustration, moving highlight and indeterminate gold track. Input and back navigation are blocked while pending; duplicate queued callbacks cannot submit twice. Acceptance and failure clear the overlay immediately. Failure preserves the cart, reports an accessible inline error and keeps the retry button available.
- At large accessibility text sizes, the phone navigation uses the shorter Shop label for Categories, retaining the Categories tooltip. The catalog reflows to one column when needed.

## Asset provenance

The standalone full-resolution Master-pack splash could not be found. Its approximately 260×525 montage panel was used to reconstruct a sharper portrait with built-in ImageGen. The new artwork is **a reconstruction of the requested composition, not the exact original photograph**. It is decorative splash artwork; authentic sellable-product photography remains unchanged.

See [asset mapping and dimensions](../SPLASH_AND_MOTION_ASSET_MAP_2026-10-06.md) and [generation log](../IMAGEGEN_LOG.md). Source Downloads and preserved originals were not altered.

## Automated validation

- Full Flutter suite: **121 passed, 1 skipped**. The skipped live-backend test requires `LIVE_API_ORIGIN`.
- Controlled startup tests hold image loading for eight seconds, verify the visible opening still receives its full duration, verify once-only completion, reduced motion, error fallback and disposal before image readiness.
- Checkout lifecycle tests hold both address and order acceptance requests, test queued duplicate callbacks and back navigation, then exercise acceptance and failure/retry.
- Loading-panel tests cover 320/360/390/430 px viewports, short landscape, 200% text, hidden tickers, semantics and reduced motion.
- Existing catalog, shared quantity controls, stock limits, gallery, wishlist, navigation, location and checkout journey tests remain passing.
- Existing Home, storefront responsiveness and complete shopping-journey tests were rerun after the final benefit-photo shape adjustment; see [final Home checks](portrait-motion-final-home-tests.log).
- Final analysis reports no errors or warnings; seven pre-existing informational brace-style lints remain in API and API-test files.

Evidence: [test log](portrait-motion-full-tests.log), [analysis log](portrait-motion-analyze.log), [APK build log](portrait-motion-apk-build.log).

## Native Android review

The audit uses the `jw_pixel` Android 16 emulator at 1080×2400 and physical density 420 (approximately 411 dp wide). Home, the complete category hero, catalog cards and discovery crops were inspected in the actual Android app. Native 200% text screenshots confirm the loading panel reflows and the catalog becomes one column.

The preview repository resolves demonstration orders immediately. To inspect a sustained pending animation without introducing production delays or sending an order, `tool/native_order_motion_audit.dart` supplies a separate clearly labelled QA entry point. The actual loading component is used unchanged; its Complete QA request action clears it immediately. The final app's normal entry point is restored for delivery.

The final cold-launch recording shows the portrait appear before native branding, followed by the growing gold line and the transition into Home. This confirms the corrected visible display time. Native discovery-card selection was also checked: Leather Polish becomes selected, the 1-product result appears, and the catalog scrolls into view.

The final APK was reinstalled after the benefit-photo adjustment. Its square benefit frames and large-text Shop navigation label were inspected natively. Original emulator settings (density override 320, font scale 1.0) were restored after QA, with the delivered app launched.

Screenshots and recordings:

- [Home and square shortcuts](portrait-motion-home.png)
- [Square benefit photographs](portrait-motion-benefit-squares.png)
- [Final navigation at 200% text](portrait-motion-navigation-text-200.png)
- [Full mascot category hero](portrait-motion-category-hero.png)
- [Product cards](portrait-motion-products.png)
- [Rectangular discovery cards](portrait-motion-discovery.png)
- [Native order animation](native-order-motion.mp4)
- [Order panel at 200% text](native-order-motion-text-200.png)
- [Portrait opening recording](portrait-splash-native.mp4)
- [Portrait splash still](portrait-splash-final.png)
- [Native category-selection result](portrait-motion-category-selection.png)

The APK is a development preview with four fixture products and demonstration checkout/orders. The native motion audit and widget tests do not verify a production payment, SMS, fulfilment system or backend capacity.

## Demo access

Install `build/app/outputs/flutter-apk/jimmy-wax-portrait-motion.apk`.

Phone: **+91 9800000001**. OTP: **123456**. No real SMS is sent. Guest browsing and cart actions remain available.

Build identification and SHA-256 are included in `build/app/outputs/flutter-apk/START-DEMO.txt`. The temporary `jimmy-wax-order-motion-qa.apk` is an audit harness, not the customer demo to install.

Delivered profile APK: **108,649,611 bytes**. SHA-256: `F7FA65E8FB27854F40D4B12F7583D98A82300917C44AF498E08288C12A90233E`.
