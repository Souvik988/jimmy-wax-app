# Mascot experience: implementation report

Status date: 2026-10-02. Scope: mobile-number sign-in, OTP verification, signed-in confirmation, empty cart, empty orders, order placed, care-guide encouragement.

## Source concepts → screens

The 12 owner-supplied PNGs live unchanged in `assets/design/mascot/` and are **not** in any bundle declaration. They informed composition, pose, hierarchy and mood only.

| Screen | Concept informing it | Native Flutter implementation | Runtime art (full-screen scene) |
| --- | --- | --- | --- |
| Enter mobile number | `enter_mobile_number` art + screen | `lib/features/auth/phone_sign_in_screen.dart` | `..._scene_welcome_v01.jpg` |
| OTP verification (+ resend state) | `otp_verification` art + screen | `otp_verification_screen.dart`, `otp_code_field.dart` | `..._scene_otp_v01.jpg` |
| Signed-in success | `sign_in_success` art + screen | `sign_in_success_screen.dart` | `..._scene_signed_in_v01.jpg` |
| Order placed | `order_success` art + screen | `OrderSuccessScreen` in `lib/main.dart` | `..._scene_order_placed_v01.jpg` |
| Empty cart | `empty_cart` art + screen | `CartScreen` → `MascotEmptyState` | `..._scene_empty_cart_v01.jpg` |
| Empty orders | `empty_orders` art + screen | `OrdersScreen` → `MascotEmptyState` | `..._scene_empty_orders_v01.jpg` |
| Care guide encouragement | none supplied (see gaps) | `CareGuideScreen` progress + milestone card | reuses `cheer` |
| Resend-code state | OTP art as reference | native timer/button state, no new image | OTP scene |

## Native vs. image

Everything the customer reads or touches (except the baked logo/taglines noted above) is a Flutter widget: titles, phone field, country selector, OTP boxes, countdown, buttons, consent links, order ID / delivery / payment / line items, progress counters. Images are the owner's scene artwork. No phone frame, no screenshot UI.

Shared components:

- `lib/features/mascot/mascot_view.dart`: `MascotSceneArt` (6 scenes: asset, screen-reader label, scrim start/strength, edge colour), `MascotScene` (full-bleed backdrop, scrim, keyboard dimming, art-free fallback), `SceneContent` (bottom-anchored, scrollable, keyboard-aware native content with an optional pinned footer, 24 dp side margins), `MascotEmptyState`, plus `MascotPose.cheer` / `MascotView` for the in-card cut-out (220 ms fade/rise, optional 3-pulse sparkle, reduced motion gives a static image).
- `lib/core/ui/gold_button.dart`: `GoldButton` moved out of `main.dart` so feature modules can use it without importing the app file.
- `lib/core/data/otp_failure.dart`: typed `OtpFailure` (invalid code, expired, rate-limited, network, unavailable, unknown), customer copy, and `maskPhone`.

## Accepted runtime assets

**Owner direction (2026-10-02): use the supplied concept images as the full-screen backgrounds, as supplied, and put the native UI on top.** This supersedes the earlier "mascot-only cut-out" approach and the brief's caution about generated bottle labels: the scenes include the generated packaging and logo exactly as the owner supplied them.

Registered in `pubspec.yaml` (`assets/runtime/mascot/`) and `docs/ASSET_MANIFEST.md` (MSC-01 to MSC-07):

- Six scene backdrops `jimmy_wax_mascot_scene_{welcome,otp,signed_in,order_placed,empty_cart,empty_orders}_v01.jpg`: the owner's concept art with **no edits**; only PNG to JPEG (q90, 941x1672, about 280-330 KB each) for app size. The originals stay untouched in `assets/design/mascot/concepts/`. The six mockups are not bundled.
- One cut-out, `jimmy_wax_mascot_cheer_v01.webp`, still used inside the care-guide milestone card.

How a scene is laid out (`MascotScene` in `lib/features/mascot/mascot_view.dart`): the image is scaled to screen width and pinned to the top; a dark warm scrim fades in below the artwork (`scrimStart`, a fraction of the image height per scene) so native headings, fields and buttons sit on a calm surface, as in the mockups. The scrim fully hides baked copy that must not show: the headline/subtitle that become native text, the **sample number "+91 98765 43210"** on the OTP art, and the generic order lines on the order art. On the sign-in success art the baked "You're In!" copy is kept and only the buttons are native. Taller phones extend the artwork's bottom edge colour (no seam). When the keyboard opens the artwork is dimmed to 93% so inputs stay legible. The app-wide leather backdrop is unchanged for every other screen; scene screens are opaque and cover it.

What is baked into the images (and therefore not native): the JIMMY WAX logo lockup, the script taglines ("Shine brighter every step", "Secure steps..."), and on the sign-in success scene the headline and welcome copy. These do not scale with system text size; the scene's semantic label carries the same words for screen readers.

## Accessibility and motion

- Every mascot image has a semantic label; sparkles are excluded from semantics.
- Reduced motion (`MediaQuery.disableAnimations`): no entrance animation, no sparkle; the image appears immediately.
- Motion is capped: the small in-card mascot has one 220 ms entrance and three 0.5 s sparkle pulses; the full-screen scenes are static (the art carries its own glow). The keyboard dimming fades in over 180 ms (instant under reduced motion).
- OTP field exposes "Verification code, 6 digits" with "n of 6 digits entered"; errors are live regions; the countdown has a spoken "can request a new code in N seconds" label.
- Touch targets ≥ 48 dp (country selector, resend, edit-number, links, buttons). Content is bottom-anchored in a scroll view; on the OTP and order screens the primary buttons are pinned below it so they stay reachable with large text and the keyboard open.
- Tested at 360×800 and 320×640 with 2× text scale and reduced motion.

## Behaviour (what is real)

- **Mobile number**: India (+91) only, because the order/address contracts accept `^[6-9][0-9]{9}$`. Input is digits-only, grouped `98765 43210`, tolerant of pasted `+91 …`. Placeholder only; nothing prefilled. The server call is `requestPhoneOtp` → Supabase `signInWithOtp(phone:)`. The OTP screen opens only after the call completes; errors (rate limit, offline, backend without SMS provider) stay on the phone screen.
- **OTP**: single managed `TextField` over six boxes with `AutofillHints.oneTimeCode`, paste sanitising, numeric keyboard; `verifyPhoneOtp` → Supabase `verifyOTP(type: sms)`. Wrong/expired codes clear the field; offline keeps the typed code for a one-tap retry. Resend has a 30 s cooldown (configurable), restarts after a successful resend, and surfaces server rate limits. The phone number is shown masked (`+91 ••••••3210`); the code is never logged or stored.
- **Sign-in success**: shows the owner's "You're In!" scene; never blocks; "Start Shopping" and "Explore Care Kits" dismiss the whole flow back to where it started. The shell merges any guest cart into the account cart on the auth event (`mergeGuestCart`: quantities add, capped by stock and 10/line, unavailable lines kept) and persists the merged cart.
- **Account**: signed-in phone customers show a masked number in the account card (`currentEmail` returns email, else masked phone).
- **Empty cart / orders**: shown only when `cart.isEmpty` / the latest-order query returned nothing. The app shows its loading/error screen before the shell, so these states never stand in for loading. A cart holding unavailable lines is not empty and shows the lines.
- **Order placed**: all values come from the server order returned by `placeOrder` (id, lines from the server snapshot, payable) plus `store_settings.delivery_estimate`; payment is labelled "Cash on Delivery … pay on delivery" and is not claimed as paid. No client-created ids or totals.
- **Care guide**: steps can be ticked ("n of 4 steps done"); the mascot appears only when all four are done. Progress is per visit (not persisted).

## API dependencies

| Need | Dependency | Status |
| --- | --- | --- |
| Send OTP | Supabase Auth `signInWithOtp(phone)` + an SMS provider | **Not configured** (blocker below) |
| Verify OTP | Supabase Auth `verifyOTP(type: sms)` | Same |
| Session → customer data | existing `loadUserData`, RLS tables | Existing |
| Order confirmation | existing `placeOrder` trigger + `store_settings` | Existing |

## Test evidence

`flutter test -j 1`: 41 passing (25 pre-existing, adjusted for new copy/labels, + 16 in `test/mascot_flows_test.dart`). Use `-j 1`: parallel test processes run out of memory on the 8 GB dev machine while the emulator is running. New coverage: phone validation/formatting/paste, pending state without double-send, rate-limit/offline/unavailable errors, 48 dp targets, 320×640 at 2× text with reduced motion; OTP sanitising + autofill hint + semantics, incomplete code, wrong/expired/rate-limited/offline recovery, resend countdown/availability/rate-limit/success, edit-number; mascot semantics, reduced-motion (no running animations), bounded sparkle, asset paths; end-to-end guest cart survives sign-in; empty cart only when empty. `flutter analyze`: no errors or warnings (11 pre-existing info lints). Visual checks were captured on the named Android emulator profile `jw_pixel` (1080×2400, debug build with `ENABLE_PREVIEW_CATALOG=true`): phone entry with keyboard, OTP entry, signed-in success, empty cart, empty orders, checkout stepper, order placed (screenshots in `docs/qa/`: `e3`–`e8`, `g1`, `g2`). The order id shown there (`JW-PREVIEW-0001`) is a preview-fixture id, not a server id.

Real API behaviour tested: none against a live Supabase project. The Supabase OTP methods and their error mapping (`429`/`over_sms_send_rate_limit`, `otp_expired`, provider-disabled, timeout/socket) are written to the SDK contract but are exercised only through the in-memory fake (`test/support/fake_store_repository.dart`). They need a project with SMS configured to verify.

## Fixture-only

- `PreviewStoreRepository` (only when `ENABLE_PREVIEW_CATALOG=true` outside production) accepts the fixture code `123456` and sends no SMS. Production builds never select it.
- Preview starts signed in; sign out from Profile to see the flow.

## Intentional omissions

- No native sparkle or confetti on the order screen (the art has its own); no separately generated imagery. The owner-supplied scenes (with their generated packaging) are used as supplied.
- No country list beyond India until delivery expands.
- Terms/Privacy links open the existing "setup required" policy screens because official legal copy has not been supplied.
- "Saving an item" mascot milestone is not implemented (only care-guide completion and post-sign-in); the order list shows only the latest order because that is what the data layer returns.
- Pending actions that triggered sign-in (e.g. "save to wishlist") are not auto-replayed; the customer returns to the same screen and repeats the tap.
- The legacy email/password screen is kept as "Use email instead".
- Riverpod/go_router migration (see FLUTTER_ARCHITECTURE.md) is not part of this change; the new modules are feature-first and repository-injected so they migrate cleanly.
