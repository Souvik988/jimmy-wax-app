# Jimmy Wax UI proportions and native Android audit

The existing espresso/champagne brand, navigation, product catalog and shared cart architecture are preserved. This pass addresses readable sizing, responsive content and purposeful feedback. Native Android is the visual review surface; the browser is not used following the owner's instruction.

## Rules applied

- Shared Android controls have a minimum 48 dp target; visual icons can remain smaller inside it. [Android accessibility guidance](https://support.google.com/accessibility/android/answer/7101858).
- Small semantic text roles meet 4.5:1 contrast on their intended solid surfaces. Separate secondary ink is used on cream search surfaces. Error red was raised after a measured 4.35:1 failure on the warmest card. This does not claim every photographic/composited background has been automatically certified. [WCAG contrast](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html).
- Content grows, wraps or scrolls at 200% text rather than shrinking the customer's font preference. Buttons grow vertically, prices wrap, summaries constrain both columns and short viewports scroll. [WCAG text resizing](https://www.w3.org/WAI/WCAG22/Understanding/resize-text.html), [Flutter accessibility](https://docs.flutter.dev/ui/accessibility).
- Use available layout constraints for grids and toolbars. Phone grids keep two columns at normal sizes and reflow to one when large text needs readable card widths. [Flutter adaptive layouts](https://docs.flutter.dev/ui/adaptive-responsive/best-practices).
- Editorial headlines use bundled, OFL-licensed Libre Baskerville (`JimmyEditorial`); functional UI uses the existing sans-serif hierarchy. Body copy is 16 with generous leading, secondary product information uses smaller roles. The font is bundled so Android does not silently substitute the previously unavailable Georgia family. [Material typography](https://m3.material.io/styles/typography/applying-type).
- Product imagery, names, essential attributes and prices remain visible and scannable with working shopping controls. [Baymard product-list research](https://baymard.com/blog/product-listing-page-plp-ux).
- Category, cart, wishlist, care-step and testimonial feedback remain tied to actual actions. Reduced-motion settings are respected; a wishlist controller lifecycle error under reduced motion was fixed.

## Implemented changes

Shared button sizing, product cards/list rows, price blocks, cart quantity controls, search, category/catalog toolbars, product reviews/related items, empty states, checkout and care-step layouts now accommodate larger text. Home's photographic texture is subdued beneath a darker scrim. The existing category artwork and testimonial upper-image/overlapping-card composition are retained.

Product search now filters name, subtitle and category, offers functional suggestions and recovers from no results through Clear search. The legacy product list uses intrinsic content height instead of a fixed text/action box.

Care completion presents the mascot freely on the page, with a restrained warm radial glow and native confirmation copy. Its old brown rectangle is replaced by a transparent cutout. The approved full-screen authentication and order-success scenes remain intact.

### Mascot asset

- Runtime file: `assets/runtime/mascot/jimmy_wax_mascot_cheer_cutout_v02.png`.
- Method: built-in ImageGen edit of the existing cheer artwork, transparent background.
- Prompt intent: remove the rectangular brown background; preserve the character's face, hair, raised fists, navy waistcoat, white shirt, bow tie, gold monogram and illustration style; isolate on true transparent alpha with no frame or added text/objects.
- Verified PNG RGBA, 1089×1444, alpha range 0–255. Original asset retained.

## Ola integration

The existing Ola Maps client and configured key are preserved. Autocomplete has a 380 ms debounce, manual PIN recovery and readable permission/network/rate-limit errors. Stale responses are now invalidated immediately when the customer types or clears the field. [Official autocomplete documentation](https://maps.olakrutrim.com/docs/places-apis/autocomplete-api).

Automated location coverage exercises GPS outcomes, permissions, PIN lookup, debounce, search errors and checkout prefill with controlled fakes. A configured key alone does not prove live GPS accuracy or backend serviceability. No credential values are included in this report.

## Verification

Automated suite: 105 passing, 1 live-backend test skipped. The sizing regression covers 18 shopping/account screens at 200% text, 360×800 portrait and 800×360 landscape, including initial and bottom scroll positions. Existing tests cover phone/category/testimonial widths and authentication keyboard flows. Contrast, complete Home shortcut names, 48 dp quantity targets and product search regressions pass. Analyzer: no errors or warnings; seven existing informational brace-style lints remain in API implementation/tests.

## Native Android results

- Local `jw_pixel`, Android 16, 1080×2400, profile build installed as `com.example.jimmy_wax_app`.
- The emulator had a 320 density override over its physical 420 density. Both were reviewed; native 420 corresponds to approximately 411 logical pixels across. The 200% Android font preference was also exercised. Original density/font preferences are restored after QA.
- Home: artwork crop, calmer background, discovery shortcuts, best-seller cards and bottom navigation checked.
- Categories: All selected and all four preview products visible; native product cards checked. Large text reflows toolbar and grid to one readable column.
- Add: confirmed cart badge increases to one. Product image opens the existing detail route. Detail gallery, type hierarchy, price/MRP/discount, stock and pinned cart action checked.
- Cart: quantity, summary and pinned checkout action inspected. Native semantics revealed compact visual density shrank quantity/remove targets to 40 dp despite a 48 constraint; explicit standard density fixes this, covered by a regression.
- Authentication: preview phone `9800000001` and fixture OTP `123456` reach the supplied sign-in success scene. No real SMS was sent. The existing cart survives sign-in and checkout resumes with saved delivery area fields.
- Home testimonial page control switches to the second testimonial. The upper image remains wide, cards overlap its lower edge and continue over a dark gradient. The care selector changes the image/copy to Apply.
- All four care-guide completion controls update the progress bar. Completion shows the new transparent mascot on the open page, without the old square frame.
- Delivery intro/manual sheet inspected; long placeholder example is moved to separate wrapping guidance. Live Ola lookup and serviceability are not certified: the emulator reports no internet during this review. Controlled tests cover these responses.
- The generic Flutter icon in the Android 12+ system splash is suppressed so the espresso launch window leads into the app's existing branded cinematic opening.

### Evidence

Native screenshots in this directory: `native-ui-home.png`, `native-ui-home-large-text.png`, `native-ui-categories.png`, `native-ui-product-grid.png`, `native-ui-product-details.png`, `native-ui-cart.png`, `native-ui-checkout.png`, `native-ui-sign-in-success.png`, `native-ui-testimonials.png`, `native-ui-care-complete.png`, `native-ui-location-manual.png`, `native-ui-categories-large-text.png`. These are emulator captures, not browser screenshots. Final large-text Home capture confirms Accessories and Gift Pack remain fully readable after horizontal scrolling. The final installed build is left on Home with font scale 1.0 and the original 320 density override restored.

### Review build

`build/app/outputs/flutter-apk/jimmy-wax-ui-refined.apk` is a development preview build with explicit `ENABLE_PREVIEW_CATALOG=true` and the existing local Ola configuration. It is suitable for UI review; it is not a production backend/payment certification or a store-signed release.

Build command: `./tool/build_mirror.ps1 build apk --profile --no-pub --dart-define-from-file=.env.local.json --dart-define=ENABLE_PREVIEW_CATALOG=true`.

Full test log: `ui-refinement-full-tests.log`; native build log: `ui-refinement-android-build.log`; analyzer log: `ui-refinement-analyze.log`.

Final APK SHA-256: `DF0064D8648384BB1EC1638B67824E7044E1C501AD2327DBE713202887E8E856`.
