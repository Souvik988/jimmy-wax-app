# Prompt 3 — Build the JIMMY WAX mascot authentication and state experience

Copy this whole document into the Flutter implementation session after it has read the existing Flutter master prompt. Execute it in the existing JIMMY WAX project; do not create a separate demo application.

## Mission

Build a production-quality JIMMY WAX mascot experience for authentication, OTP, success, empty-state, care-guide encouragement, and post-order moments. The mascot is the fictional illustrated schoolboy already present on the authentic TWINKLE SHINE label: dark swept hair, warm friendly expression, navy school uniform with restrained gold details, white shirt, polished black shoes, and a confident but gentle personality.

The owner supplied six illustration concepts and six full mobile-screen mockups. They are now in the project and must guide the implementation. Build a real accessible Flutter experience from them: no screenshot UI, no rasterized buttons/forms/OTP digits, no hard-coded phone frame, and no fake product packaging. The screens should feel premium, warm, secure, and distinctly JIMMY WAX rather than generic fintech or childish cartoon software.

## Required reading and sources of truth

Read before changing code:

- `AGENTS.md`, `docs/GOAL.md`, `docs/UI_INVENTORY.md`, `docs/ASSET_MANIFEST.md`, `docs/VISUAL_QA.md`, `docs/BACKEND_ARCHITECTURE.md`, and `docs/LOCAL_BACKEND.md`.
- `docs/MASCOT_ASSET_LIBRARY.md` for the exact filenames and asset policy.
- `assets/design/mascot/concepts/` and `assets/design/mascot/mockups/`.
- Existing `assets/runtime/`, `master_ui_pack/`, Flutter theme/data code, tests, and `pubspec.yaml`.

Existing approved product photographs are the truth for bottles, labels, pouches, cloths, brushes, shoes, and packaging. The imported concepts may be used as composition, mascot-pose, hierarchy, mood, and color reference. Do not use their rendered product/package/logo/text pixels as production truth. Use existing authentic images when a production screen shows a product, and render ordinary words, values, icons, fields, and buttons natively.

## Asset policy

1. Retain all 12 owner-supplied files unchanged in `assets/design/mascot/`; they are design sources and must not be deleted or overwritten.
2. Do not add `assets/design/mascot/` to runtime bundle declarations merely to display full mockup screenshots inside the app.
3. Before creating a runtime mascot asset, audit whether an existing approved asset is sufficient. If a new mascot cutout/background is truly needed, follow the local image-generation protocol: one high-quality reference-led attempt per asset, inspect it, accept it or use the supplied authentic fallback. Do not repeatedly regenerate without the owner's instruction.
4. Add only accepted, optimized runtime assets to `assets/runtime/mascot/`, register them in `pubspec.yaml`, add them to `docs/ASSET_MANIFEST.md`, and give them semantic alt/Flutter labels. Use versioned names and never overwrite approved art.
5. The mascot's movement must be a small native Flutter animation or a properly licensed animation asset. Avoid auto-playing high-frame-rate video, giant GIFs, or a new heavy animation framework for a single motion. Respect reduced motion.

## Design system

Keep the established JIMMY WAX atmosphere:

- Espresso `#0B0806`, dark brown/mahogany surfaces, cognac leather, warm cream text, packaging navy, restrained champagne gold.
- Editorial serif for only key display titles; clear sans-serif for forms and controls.
- Gold means focus, progress, confirmation, or primary action; it must never be the only conveyer of status.
- Use material icons/SVG-like Flutter icons, not emoji or improvised brand marks.
- Keep text contrast, touch targets, safe areas, keyboard behavior, readable large text, and screen-reader labels correct.
- Use shared tokens and reusable components. Do not create a separate visual language for auth screens.

Mascot usage should be purposeful, not constant. He welcomes, reassures, celebrates, and encourages. He should occupy no more than the upper visual section on form screens, never obscure an input or CTA, and never block a user who has selected reduced motion.

## Build these production flows

### 1. Enter mobile number

Use `jimmy_wax_mascot_enter_mobile_number_*_v01.png` as visual reference. Build a native phone input screen with country selector, accessible telephone keyboard, correctly formatted example/placeholder, validation, loading state, error state, legal consent copy supplied from the backend/content source, back/close behavior, and a primary `Continue` or `Send code` action.

The mascot has a quiet welcome gesture. Use a low-amplitude entrance fade/translate of 180–250 ms only when motion is allowed. Do not use a fake or prefilled customer number. Do not claim a message was sent until the server has confirmed it.

### 2. OTP verification and resend states

Use `jimmy_wax_mascot_otp_verification_*_v01.png` as reference. Build a real six-digit OTP flow with native digit fields or a managed one-time-code input, system autofill, pasted-code support, focus movement, accessible labels, edit-number, expiry/retry behavior, resend countdown, resend availability, pending request state, wrong-code/expired-code messages, rate-limit response, and network recovery.

Do not render OTP digits in an image. Do not log the OTP. Do not expose a phone number beyond a masked form. The mascot points toward the code area in a calm, non-distracting way. The resend state changes native copy/button state and maybe a small twinkle pulse; it does not need a new full screen image.

### 3. Successful sign-in

Use `jimmy_wax_mascot_sign_in_success_*_v01.png` as reference. Build a short confirmation route or an accessible in-place success transition showing `You’re in` / welcome content from native text, then continue deterministically to the intended destination. Restore the interrupted shopping activity, cart, filters, and draft safely. Avoid blocking users with a forced long animation.

### 4. Empty cart and empty orders

Use the corresponding `empty_cart` and `empty_orders` concept/mockup pairs as reference for composition only. Build native screens with truthful states, a primary recovery action, secondary exploration route, loading/error states, and deep link support. The cart may contain unavailable lines: do not show the empty-cart art when it contains unresolved items. Empty orders must be a real response from the order history endpoint rather than a default state while data is loading.

### 5. Order placed

Use the corresponding `order_success` pair as reference. Build a server-authoritative order confirmation with native order ID, paid/COD/pending status, delivery estimate, immutable order-line previews, `Track order` and `Continue shopping` actions. Mascot celebration should use limited gold sparkle motion, not a confetti burst. Never use a client-created order ID, price, or payment success claim.

### 6. Care guide and encouragement

The supplied folder has no dedicated care-guide or encouragement artwork. Use the existing approved care-guide photos under `assets/runtime/education/`, native step controls and progress, and a reusable mascot surface that follows this source art's visual system. For encouragement, show him only at milestones such as completing a care step, saving an item, or returning after sign-in. Keep the task content dominant.

## Architecture and integration

Follow the current Flutter implementation plan: feature-first modules, typed immutable models, repository boundaries, declarative routing, one state-management approach, real error states, and testable dependencies. Integrate these routes with the existing/contracted authentication and customer-state APIs instead of creating screen-local fake authentication.

Create a mascot presentation component with named poses/states rather than copying layout code into each screen. It should support a regular mode and a reduced-motion/static mode, a semantic label, responsive layout, and art-free fallback. Keep design-source asset references separate from production runtime asset references.

Create or update the relevant auth, cart, orders, and care-guide routes. Preserve existing customer data and migration seams. Run in preview/fixture mode only when explicitly configured; production must never silently fake an authentication or order result.

## Testing and acceptance

Add meaningful widget and integration coverage for:

- mobile number validation, loading, server error, and successful code-send response;
- OTP focus/autofill/paste, wrong/expired code, resend timer, resend rate limit, offline/timeout recovery, and successful sign-in continuation;
- large text, TalkBack/VoiceOver semantics, keyboard navigation, minimum touch targets, reduced motion, safe areas, and narrow phone layouts;
- empty cart/order states only when their actual data is empty;
- order confirmation against server result, pending/COD distinctions, tracking link, and interrupted checkout recovery;
- image absence/failure fallback, and zero usage of an unrelated product image for a current SKU.

Run formatter, analyzer, existing and new tests, and release/profile visual checks on a named Android device profile. Test screens at least at 360 × 800 and one larger phone size. Capture comparison screenshots for review; do not compare product-label text in generated mockups as product truth.

## Required deliverables

- Working native Flutter screens and reusable mascot presentation component.
- Any accepted production mascot assets in `assets/runtime/mascot/`, registered and documented; source concepts remain under `assets/design/mascot/`.
- Updates to the asset manifest, UI inventory, tests, and appropriate production documentation.
- `docs/build/MASCOT_IMPLEMENTATION.md` with screen/status mapping, accepted assets, accessibility/motion behavior, API dependencies, test evidence, and intentional omissions.
- `docs/build/MASCOT_NEXT_ACTION.md` with exact remaining steps and external blockers.

At the end, report which owner-supplied concepts informed each screen, which components are native Flutter, what real API behavior was tested, what is still fixture-only, and which merchant/provider details remain required. Start by auditing the existing app and the mascot library, then build the flows in the order above.
