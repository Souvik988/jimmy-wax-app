# Startup, location (Ola Maps) and ordering flow

Status date: 2026-10-05.

## The customer journey

1. **Cinematic opening.** The app opens straight into the splash (`lib/features/startup/splash_screen.dart`): slow camera push on the product scene, the wordmark resolving out of the dark with one gold shimmer, a thin gold line that draws. It plays once for 2.6 s and rests (nothing loops; reduced motion shows the final frame). The catalogue, store settings and saved location load **underneath** it, in parallel, so there is no separate spinner screen. Home appears when both the opening and the load are finished. A load failure shows the "Store unavailable" retry screen after the opening.
2. **Home.** Browsing needs no account.
3. **Location pop-up (first run only).** About 1.1 s after Home settles, a bottom sheet asks where to deliver:
   * *Use my current location* → device permission → one coarse GPS fix → Ola reverse geocode → "Delivering to Kolkata, 700012" (+ "we deliver here" / "not just yet" when the backend can say).
   * *Enter PIN or search area* → a 6-digit PIN (Ola geocode) or an area search (Ola autocomplete, debounced 380 ms).
   * *Not now* → never asked again automatically; the Home header ("Deliver to / Set your location") reopens it any time.
   The result is saved on the device and restored on the next launch. Checkout prefills city, state and PIN from it (all editable).
4. **Order.** Add to cart as a guest. At **Proceed to Checkout** (and **Buy now**) the guest goes through mobile number → OTP → "You're in!" and lands straight in checkout with the cart intact (guest and account carts merge). Then address → payment (COD) → review → order placed. Empty cart / empty orders use the owner's mascot scenes.
5. **Demo account (development / preview builds only).** Phone `9800000001`, code `123456` (the backend's documented demo account; `docs/LOCAL_BACKEND.md`). Other numbers need an SMS provider, so the app offers email, exactly like the real API. The sign-in screens print a small "Demo: 98000 00001 · code 123456" hint when `APP_ENV != production`; production builds never show it.

## Ola Maps integration

The Ola Maps **REST API** is used (not a native map SDK): the app needs address lookup, not an interactive map, and REST needs only the API key.

| Use | Endpoint |
| --- | --- |
| GPS → area | `GET /places/v1/reverse-geocode?latlng=<lat>,<lng>` |
| PIN → area | `GET /places/v1/geocode?address=<PIN>` |
| Area search | `GET /places/v1/autocomplete?input=<text>&location=<lat>,<lng>` |

Code: `lib/core/location/` (`ola_maps_client.dart`, `location_provider.dart` over `geolocator`, `location_controller.dart` over `shared_preferences`, `delivery_location.dart`), UI in `lib/features/location/`.

### Key handling
* The key is read at build time from `OLA_MAPS_API_KEY` (`--dart-define` / `--dart-define-from-file`). It lives in the git-ignored `.env.local.json`, never in source.
* A client-side maps key is **visible inside the shipped app** by design. Restrict it in the Ola Maps console to this app's package name/SHA-1 and to the Places APIs, and set quotas. **The key was pasted into a chat session during development, so rotate it before release.**
* The client never puts the key in error text or logs (`OlaFailure` carries a kind only).
* With **no key the feature switches itself off**: no pop-up, no header, no storage access. The app never shows an invented address (the old hard-coded "Kolkata, 700001" is gone).

### Privacy and permissions
* Android `ACCESS_COARSE_LOCATION` / `ACCESS_FINE_LOCATION` and iOS `NSLocationWhenInUseUsageDescription` are declared. Permission is requested only when the customer taps *Use my current location*, with a coarse, 15 s-limited fix.
* Coordinates go to Ola only for that lookup. On the device we keep city, state, PIN and the coordinates of the chosen area; nothing is sent to JIMMY WAX servers except the PIN already needed for serviceability and the delivery address the customer types at checkout.

### Failure handling (all covered by tests)
Location off (offer *Turn on location*) · permission declined (retry) · blocked "don't ask again" (*Open settings*) · no fix in 15 s · Ola offline / 401 / 403 / 429 / 404 / malformed (readable message, manual PIN entry always available) · stale serviceability answers ignored when the area changed meanwhile.

### Serviceability (provisional)
`StoreRepository.checkServiceability(pin)` calls `GET /v1/serviceability/{pin}` (in `contracts/api/openapi.yaml`). The current backend does not expose it yet; the app treats a missing endpoint as "unknown" and makes **no** delivery claim. When it exists the header shows a green/red dot and the pop-up says whether JIMMY WAX delivers there. The backend currently delivers to PIN 743287 only, so in Kolkata the dot will be red once the endpoint ships; that is accurate and does not block browsing.

## Configuration summary

```json
{ "APP_ENV": "development", "API_ORIGIN": "http://10.0.2.2:8080", "OLA_MAPS_API_KEY": "<key>" }
```
`./tool/build_mirror.ps1 build apk --debug --dart-define-from-file=.env.local.json --dart-define=ENABLE_PREVIEW_CATALOG=true` builds a demo that runs without Docker.

## Tests
`flutter test -j 1` (parallel runs exhaust memory on the 8 GB dev machine while the emulator is up): 96 passing. New: `location_core_test.dart` (client parsing/errors/key secrecy, controller persistence/permission outcomes/stale answers), `location_flow_test.dart` (every pop-up state, startup order, first-run-once, header, no-key behaviour, checkout gate for Cart and Buy now, address prefill, demo-account rules).

## Device notes (found while testing on the emulator)
* **Impeller on the emulator:** the Android emulator's software GL aborts Flutter's Impeller GLES backend (`blit_pass_gles.cc ... Must be able to encode GL commands`). Debug builds therefore set `EnableImpeller=false` in `android/app/src/debug/AndroidManifest.xml`. Release/profile builds on real devices keep Impeller. If a real phone ever shows the same abort, that line is the lever.
* **Launch frame:** the native launch window (and Android 12+'s system splash, `values-v31`) is now JIMMY WAX espresso `#0B0806`, so the cinematic opening starts from the same dark instead of a white flash.
* **App icon is still the default Flutter logo.** It is visible in the Android 12+ launch splash. A real launcher icon (adaptive icon foreground + background) is needed before release.
* Google's own "Location Accuracy" system dialog can appear after the permission prompt on Google-Play devices. Declining it makes the fix time out; the app then offers *Try again* and manual PIN entry (tested on the emulator).

## Verified on the Android emulator (jw_pixel, debug build, preview data, live Ola key)
Opening → Home → one-time location sheet → permission prompt → decline of the Google accuracy dialog → graceful failure → PIN `743287` resolved by the **live Ola API** to "Gaighata, 743287" with the green delivery dot → header updated → guest added a product → Cart → Proceed to Checkout → phone screen with the demo hint → demo number `9800000001` → OTP screen (masked `+91 ••••••0001`) → code `123456` → "You're in!" → Checkout with **city/state/PIN prefilled from the chosen area** and the cart intact. Screenshots: `docs/qa/a1–a7`, `b1–b6`, `c1–c2`.
Not run on the emulator: GPS success path (the Google accuracy dialog blocked the fix; covered by unit/widget tests with a fake provider) and order placement against the real Express backend.

## Home sections that were invisible (fixed 2026-10-05)
Nothing was removed from Home. Everything below the Best Sellers row (Why JIMMY WAX, the "What Customers Say" banner and carousel, the Care Ritual) was drawn **fully transparent**, so the page looked empty past that point. Cause: `ScrollReveal` (lib/core/ui/app_motion.dart) listened to one `ScrollPosition`; Flutter replaced that object just after Home's first frame, so the listener went silent and the lower sections never faded in (only the hero did). `ScrollReveal` now checks visibility after each frame until revealed and holds no scroll listener. Regression tests in `test/home_sections_test.dart` replace the scroll position and fail on the old code. Verified on the emulator: stories and ritual visible after scrolling.

## Not verified here
* Real GPS on a physical phone (the emulator's mock location was used where noted in the QA log).
* Production SMS (needs a provider) and the live Express backend (needs Docker); both outside this machine's memory budget alongside the emulator.
* Ola quota/billing and key restrictions (console settings).
