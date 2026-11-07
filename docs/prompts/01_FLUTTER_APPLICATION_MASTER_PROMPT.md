# Prompt 1 — Build the JIMMY WAX Flutter customer application

Copy this entire document into your development agent in the existing project workspace. This is an implementation request: inspect, build, integrate, verify, and maintain the handoff across all phases.

## Mission and execution agreement

Act as the principal Flutter engineer, product architect, accessibility specialist, and mobile performance engineer for JIMMY WAX / TWINKLE SHINE. Complete the existing premium, single-brand leather-care commerce application for Android and iOS. Preserve the approved design and authentic assets while delivering reliable shopping, checkout, and post-purchase journeys.

Build working code, not a design proposal, static screen collection, or generic commerce template. Work in executable phases, finish their acceptance checks, and continue automatically through independent authorized work. Ask concise, consolidated questions when missing business facts affect implementation. Record provisional assumptions and continue work that does not depend on the answers. Do not repeatedly ask whether to continue.

One initiation should start the entire phased implementation. If context or execution limits interrupt it, preserve a precise checkpoint and resume from that checkpoint. Do not claim a release, payment integration, device test, or performance target is complete without evidence. Missing production credentials should prevent the affected live integration from being marked complete; they should not prevent implementation of its adapter, contract, sandbox journey, or tests.

Default launch assumptions, subject to owner correction: India-first, INR, English with localization infrastructure, single merchant, Android and iOS, guest browsing, authenticated checkout, UPI/cards through a merchant-selected gateway, and COD only when enabled by confirmed business rules. Next.js is the operator/admin application; Express.js is the commerce backend. A public Next.js storefront is optional scope, not required for this mobile release.

The business ambition is one million registered customers. This does not specify one million simultaneous shoppers. Build a responsive mobile client for the backend's documented capacity profile. Backend capacity must be demonstrated separately; a framework choice cannot guarantee it.

## 1. Inspect the actual project before changing it

Locate the existing repository rather than creating a replacement. Current workspace: `C:\Users\MSI\OneDrive\Desktop\jimmy&wax_app`. If running elsewhere, find the corresponding project root.

Read local `AGENTS.md` instructions and these sources:

- `docs/GOAL.md`, including the later owner clarification overriding repeated asset regeneration.
- `docs/UI_INVENTORY.md`, `docs/ASSET_MANIFEST.md`, `docs/IMAGEGEN_LOG.md`, and `docs/VISUAL_QA.md`.
- `docs/BACKEND_ARCHITECTURE.md` and `docs/LOCAL_BACKEND.md`.
- `master_ui_pack/master_ui_pack.png`, authentic supplied product photographs, approved `assets/runtime/` artwork, and `assets/master/` originals.
- `pubspec.yaml`, `analysis_options.yaml`, `lib/main.dart`, `lib/core/theme/`, `lib/core/data/`, and `lib/features/product_details/`.
- Existing widget tests and fake repository, native Android/iOS configuration, and the existing database migrations, seed, and tests.

Treat code and verified current behavior as stronger evidence than historical QA notes. As audited on 2026-10-01, this is already a functioning Flutter foundation with a Supabase production adapter for authentication and persisted commerce data. Explicit `ENABLE_PREVIEW_CATALOG` selects preview fixtures. Production must never silently fall back to sample data.

The seed intentionally contains zero stock and disabled checkout pending confirmed commercial settings. Preserve that protection. Some catalog prices, delivery estimates, and policy text are reference values, not approved merchant facts.

Known issues to verify and repair:

- `lib/main.dart` is roughly 5,400 lines and combines widgets, navigation, global catalog state, and commerce behavior.
- Current state uses manual navigation and `ValueNotifier`; introduce a consistent architecture incrementally.
- Cart entries need explicit quantities and variant IDs; wishlist/reviews must use stable IDs rather than product names.
- Money conversion currently truncates minor units in places; preserve every paisa end to end.
- Order history currently focuses on the latest order; old order lines must use their immutable snapshots rather than today's product catalog.
- Search, catalog, and review loading need bounded, paginated network behavior.
- Payment choices, coupons, shipment updates, push delivery, and some post-purchase actions need genuine backend integration.
- Native release configuration needs verification, including Android internet permission, application identifiers, release signing, and bundled licensed fonts.

Produce `docs/build/FLUTTER_BASELINE.md` with implemented features, incomplete features, stale documentation, screenshots, baseline test results, risks, and a prioritized repair list. Preserve uncommitted owner work.

## 2. Use relevant skills and current official documentation

Discover and read the applicable installed skills. Use `ui-ux-pro-max` for visual consistency, accessibility, navigation, and interaction review; `frontend-design` for shared brand guidance and any web handoff; `screenshot-to-code` only when translating supplied visual references. For Flutter implementation, follow Dart/Flutter documentation and native platform conventions even if a skill contains React-specific examples.

Use `supabase:supabase` while touching the current adapter, authentication, storage, RLS, or schema. Use `supabase:supabase-postgres-best-practices` for relevant SQL review. Use `argent-screenshot-diff` when available for visual comparisons. Use `imagegen` or `imagegen-frontend-mobile` only if a required asset is genuinely missing and asset generation is authorized. Web React, shadcn, GSAP, video, or deployment skills are not Flutter dependencies.

Skills improve the workflow; they are not application libraries and should not override owner-approved branding. If an optional skill is unavailable, record the fallback and use official documentation. Do not install unrelated plugins or packages.

Verify compatible stable package versions at implementation time and commit lockfiles. Consult [Flutter architecture recommendations](https://docs.flutter.dev/app-architecture/recommendations), [Flutter performance guidance](https://docs.flutter.dev/perf/best-practices), [offline data guidance](https://docs.flutter.dev/app-architecture/design-patterns/offline-first), and [Riverpod documentation](https://riverpod.dev/docs/introduction/getting_started). Proposed product targets below are our engineering requirements, not promises made by these documentation sources.

## 3. Preserve and refine the design system

This is a premium leather-care brand: espresso and mahogany surfaces, cognac leather, cream typography, champagne-gold emphasis, authentic navy/gold packaging, and warm product photography. Preserve the recognizable JIMMY WAX identity and existing successful layouts.

Existing tokens include espresso `#0B0806`, night `#120C08`, surface `#18120E`, elevated `#211811`, gold `#E7B54A`, warm gold `#F5C968`, champagne `#F6D98B`, cognac `#8A431F`, mahogany `#4A1F12`, cream `#FFF6E8`, primary text `#FFF9F1`, and secondary text `#B9ADA0`. Refine contrast and state tokens without an unsolicited palette overhaul.

Use licensed, bundled editorial serif headlines and a readable sans-serif UI family. Resolve the existing unbundled `Georgia` font reference. Define reusable typography, spacing, radius, elevation, borders, iconography, touch targets, and motion tokens. Use one coherent set of components for product cards, price labels, buttons, form fields, quantity selectors, sheets, checkout steps, banners, timelines, and state screens.

Controls, prices, forms, and accessible UI text must be native Flutter widgets. Never flatten a screen into an image. Some approved campaign banners already contain artwork copy: preserve those approved assets, avoid duplicate text overlays, provide semantic descriptions, and do not embed new essential purchase information in raster art.

Reuse approved runtime images and preserve original masters. Do not ship rejected asset candidates or unnecessarily bundle master-resolution files. Preserve bottle shape, caps, navy/gold label, TWINKLE SHINE spelling, character illustration, pouch, brush, cloth, sponge, and packaging. Authentic photography is the fallback whenever generated product fidelity fails.

For any newly authorized asset: prepare one strong prompt, generate once, inspect against references, then accept and integrate or reject and use the authentic fallback. Do not repeatedly regenerate without owner instruction. Register accepted assets and provenance in the manifest.

If using Google Flow `flow-assets`, call `flow_capabilities` before assuming formats. Its image/video generation is asynchronous: poll the job to `COMPLETED`, require `delivery.watermarkRemoved === true`, and deliver only `delivery.localPath`. Never expose, copy, or preview `source/` or `tmp/`. If a video remains non-terminal for over five minutes, or enters `DOWNLOAD_FAILED`, `GENERATION_FAILED`, `GENERATED`, `RETRIEVING`, or `RECOVERY_REQUIRED`, call `recover_video_job` for the existing job rather than resubmitting its prompt. Images follow the same completed-job delivery rules. Supported ratios must be checked; prefer square/portrait/poster shapes for icons and avatars rather than forcing landscape.

## 4. Establish the shared API handoff before building new integrations

The Flutter and backend agents must share one canonical specification at `contracts/api/openapi.yaml`. If it exists, consume it. If it does not, create a reviewed first version with examples and schemas before adding network-dependent features. This contract is provisional until validated by the backend implementation; label fixture-only behavior clearly.

Store `contracts/api/CONTRACT_DECISIONS.md`, `contracts/api/examples/`, and a compatibility/change log alongside it. Do not maintain incompatible Flutter-only and backend-only contracts. Additions should remain compatible with already released app versions. Generate Dart transport models/client code when the chosen generator produces maintainable output; otherwise validate a typed client against the schema in CI.

The canonical API base is `/v1`. Specify stable IDs, currency/minor-unit money, UTC ISO timestamps, cursor pagination, deterministic sorting, query/filter semantics, nullable values, typed errors, correlation IDs, cart/quote versions, idempotency headers, authentication requirements, and ownership rules. Examples must include success, empty results, stale quotes, stock conflicts, validation failures, expired sessions, pending payments, and rate limiting.

Cover these capabilities:

| Area | Required contract |
| --- | --- |
| Session/customer | Managed-auth token use, profile, session expiry, sign-out, deletion/export workflow |
| Experience/catalog | Home content, categories, product/variant/media details, paginated browse/search/filter/sort, care guides, current policies |
| Cart/wishlist | Guest cart merge, versioned quantity mutations, unavailable-item conflicts, wishlist pagination |
| Address/delivery | Address CRUD, PIN-code serviceability, shipping choices, server-derived ETA and fees |
| Checkout | Versioned, expiring server quote; coupon result; order submission; customer-scoped idempotency |
| Payment | Attempts, gateway initialization, server status, pending recovery, cancellation/retry rules |
| Orders | Paginated history, snapshot details, shipment events, permitted cancellation/return/refund actions, invoice access |
| Reviews | Paginated approved reviews, verified-purchase eligibility, moderation status, upload capability |
| Engagement | Device registration, notifications, preferences and consent, support entry points |

Use typed models such as `Money`, `Product`, `ProductVariant`, `MediaAsset`, `CartLine`, `Cart`, `Address`, `DeliveryOption`, `CheckoutQuote`, `Order`, `OrderLineSnapshot`, `PaymentAttempt`, `ShipmentEvent`, `Review`, and `ApiFailure`. Keep minor units as integers plus currency. Use server-specified rounding rules and locale-aware formatting. Do not use floating-point arithmetic or drop fractional rupees.

## 5. Flutter implementation architecture

Use Flutter/Dart stable, Riverpod as the default state and dependency-injection approach, `go_router` for declarative navigation/deep links, Dio for HTTP with cancellation/interceptors, immutable models with Freezed/JSON serialization when justified, Drift/SQLite for bounded local cache and safe drafts, platform secure storage for required token/session material, and a bounded image cache for CDN media. Keep package choices minimal and documented; change a default only with a clear project-specific reason.

Preserve the root Flutter project and introduce feature-first boundaries:

```text
lib/
  app/                 # startup, configuration, router, composition
  core/
    theme/
    networking/
    storage/
    observability/
    errors/
    ui/
  features/
    session/
    home/
    catalog/
    search/
    product/
    cart/
    wishlist/
    addresses/
    checkout/
    payments/
    orders/
    reviews/
    notifications/
    account/
    support/
```

Within features, separate presentation, state/application orchestration, data adapters, and domain rules where complexity warrants it. Avoid empty layers, a use-case class for every trivial getter, or cyclic dependencies. Widgets render state and dispatch actions; they do not calculate authoritative totals or access databases directly.

Introduce repository interfaces and use the existing `StoreRepository` as a migration seam. Keep the current Supabase adapter functional during transition; add the Express adapter behind explicit environment/domain configuration. Each domain has one production write authority. Never dual-write carts, orders, or inventory to both systems. Remove superseded adapters only after parity and migration verification.

Represent loading, fresh/stale data, empty, offline, validation/conflict, retryable failure, and terminal failure explicitly. Use a narrow state subscription per component, dispose resources correctly, and keep navigation state separate from server data. Maintain one documented source of truth for cart, identity, and checkout state.

## 6. Complete the customer journey

### Discover and choose

- Fast startup with immediate useful content; do not add an artificial splash delay or compulsory onboarding.
- Guest browsing and optional, skippable brand introduction.
- Home with authentic campaigns, useful categories, best sellers, kits, care education, and recently viewed items only when meaningful data exists.
- Paginated catalog and search with debounce, cancellation, typo-tolerant server search when available, stable filters/sort, recent searches, and honest empty results.
- Product gallery with zoom/share, clear variants, current price/MRP, real ratings, suitability, approved benefits, how-to-use instructions, contents, delivery eligibility, and related items.
- Explicit out-of-stock/unavailable states and variant selection. Do not quietly select a different variant or present invented stock urgency.
- Wishlist using stable IDs, optimistic feedback with rollback, and guest-to-account merge rules.

### Cart and account

- Persist a guest cart safely; after sign-in merge deterministically against the server cart with quantity limits, stock validation, and clear conflict explanations.
- Quantity changes use cart versions; preserve unavailable items visibly until the customer resolves them instead of silently dropping them.
- Support validated coupons with eligibility/expiry/minimum-spend explanations from the backend.
- Display a clear subtotal/discount/shipping/tax/total breakdown; identify provisional estimates until a server quote is available.
- Authentication should return the customer to their interrupted action and preserve safe cart/address drafts. Provide sign-out, session-expired handling, and accessible recovery flows.
- Address forms support autofill, semantic keyboards, country-appropriate validation, saved selection, editing, and serviceability errors. Avoid requesting unnecessary location permission.

### Checkout and payment

- Build Address → Payment → Review with editable previous steps and persistent safe progress.
- Request a fresh server quote; show changes to price, shipping, availability, or coupon eligibility before purchase confirmation.
- Model checkout as a state machine including editing, quoting, ready, submitting, payment required, payment pending, confirmed, COD confirmed, recoverable failure, and cancelled/expired states.
- Keep order status separate from payment status. COD confirmation must show money due; online payment success requires authoritative server verification.
- Generate and persist an idempotency key for the exact submission; reuse it after uncertain responses. Changed intent gets a new key only after the existing uncertain/pending purchase is resolved or explicitly cancelled through the backend. Cart edits after a timeout must not create a second charge. Do not retry a purchase blindly.
- Use the chosen provider's official Flutter SDK/hosted payment flow. Never collect/store raw card credentials, CVV, or UPI PIN, and never embed provider secrets.
- SDK callbacks are provisional. Query the backend for verified payment/order status. Handle delayed webhooks, duplicated callbacks, SDK cancellation, backgrounding, app termination, and network loss.
- Persist only the safe order/attempt identifiers needed to recover. Returning to the app must recover the actual attempt instead of charging again or displaying a false failure.
- Show pending status with a helpful recovery path. A failed payment attempt does not necessarily mean the order disappeared; follow the backend's retry eligibility and reservation state.

### After purchase and ongoing use

- Genuine order confirmation, complete paginated order history, immutable line/address/price snapshots, and actual shipment timelines.
- Tracking push notifications deep-link to authorized order details; refresh authoritative data on foreground/route entry. Handle device-token rotation and unregister/reassign account bindings on sign-out or account changes. Poll with backoff only while useful; use realtime selectively.
- Cancellation, return requests, refund progress, invoice access, and reorder follow merchant policy. Reorder creates a new cart using current availability/prices.
- Reviews support verified-purchase rules, text/photos, pending moderation, abuse reporting, and clear publication status. Approved public photos must be accessible through the agreed delivery path without leaking private uploads.
- Account/profile, addresses, notification preferences, support, approved terms/privacy, account deletion, and permission explanations must work.
- Retention should use useful care reminders, consented stock alerts, reorder assistance, and contextual recommendations. Never fabricate reviews, scarcity, sale timers, or opt customers into marketing by default.

## 7. Resilience, security, and privacy

Cache catalog/home/care content with timestamps, bounded retention, and background revalidation. Display stale/offline status when it matters. Guest cart drafts may be edited offline, then reconciled; checkout, stock confirmation, payment, refunds, and authoritative order mutations require the server.

Retry safe reads with bounded backoff/jitter. Retry writes only when the API provides idempotency or explicit safe semantics. Handle timeouts as uncertain outcomes when appropriate. Honor rate-limit retry instructions. Cancel obsolete search requests and prevent older responses from replacing newer results.

Use a single-flight refresh process, bound replay attempts, and recover cleanly from revoked sessions. Partition local state per account and clear sensitive cached data on sign-out/account deletion. Do not place sensitive data in logs, analytics, URLs, or crash attachments. Store the minimum required personal data locally and redact diagnostics.

Use TLS and secure platform storage where appropriate. Configuration in Flutter is public: only public app identifiers, API origins, and allowed publishable keys belong there. Backend secrets, service-role keys, signing keys, and payment credentials never belong in the binary. Validate deep links and avoid untrusted arbitrary redirects. Keep third-party SDK permissions/data collection minimal and documented.

## 8. Mobile smoothness and accessibility acceptance

Set measurable budgets and document the device/network/build/test scenario. Proposed initial targets, to confirm against baseline:

- Cached useful first screen within 1 second after a warm launch; useful cold-start content within 2.5 seconds on the named representative midrange Android device under the agreed network profile.
- Tap feedback within 100 ms; common transitions about 150–300 ms and interruptible.
- At least 99% of frames in defined catalog/cart/checkout benchmark journeys meet the display's frame budget, approximately 16.7 ms at 60 Hz and 8.3 ms at 120 Hz. Record UI and raster timings separately.
- No monotonic memory growth after repeated browse/gallery/cart/navigation journeys; bounded decoded image cache and no catastrophic startup downloads.
- Staged-rollout crash-free sessions target at least 99.9%, with ANR monitoring and documented calculation. This is a production monitoring target, not a prelaunch test result.

Use lazy lists/slivers, appropriate image dimensions and decode sizes, selective rebuilds, limited nearby prefetch, and background isolates for genuinely expensive CPU tasks. Profile blur/clipping/compositing and any animation that affects shopping. Keep local bundled imagery as fallback only when it matches the same stable product/media identity; unfamiliar products need a native unavailable-media state instead of another product's photograph. Do not preload the entire catalog or all reviews at startup.

Verify small 320/360 logical-pixel layouts, typical phones, large text, landscape, and tablet adaptation without horizontal overflow or hidden checkout controls. Provide minimum 48 logical-pixel mobile touch targets, readable contrast, text scaling, safe areas, clear focus, semantic labels, TalkBack/VoiceOver reading order, and reduced-motion behavior. Do not rely on color, gestures, or icons alone for critical meaning.

Protect back behavior and preserve scroll/filter/cart/form state. Checkout must remain understandable with a screen reader and keyboard. Test it on actual Android/iOS runtimes; a Flutter web preview alone does not validate native accessibility, SDK integration, signing, or rendering performance.

## 9. Phases and completion gates

| Phase | Deliverable and gate |
| --- | --- |
| F0 — Audit | Verified baseline, current feature map, screenshots, business assumptions, meaningful existing checks run or limitations recorded |
| F1 — Contract | Canonical API/domain specification, typed transport examples, error/state models, development fixture adapter and contract checks |
| F2 — Structure | Feature extraction, Riverpod/router/configuration, money/ID/cart/order model repairs, existing visible flows preserved |
| F3 — Shopping | Home/catalog/search/product/cart/wishlist/account/addresses integrated against the contract, pagination and guest merge verified |
| F4 — Purchase | Server quote, payment/COD flows, submission idempotency, pending/restart recovery, history and snapshots verified in sandbox/staging |
| F5 — Post-purchase | Live shipment data, eligible cancellation/returns/refunds, invoices, reviews/moderation, preferences, notification routes, support/content |
| F6 — Quality | Accessibility/device/golden checks, resilience journeys, release-profile performance evidence, privacy/security review |
| F7 — Release | Native IDs, signing/capabilities/permissions, CI artifacts, staging integration, rollout/rollback guide, production readiness checklist with honest blockers |

At each gate, fix relevant failures before claiming completion. Continue work on independent phases when a real external dependency blocks one feature; preserve the blocked status explicitly.

## 10. Verification and deliverables

Preserve useful existing widget coverage. Add meaningful unit/repository/contract tests for money precision, guest merge, cart versions, stale quotes, authorization errors, session refresh, and restart recovery. Add integration journeys for guest browsing/cart followed by sign-in and purchase, changed stock/price, payment pending then confirmed, payment cancellation, duplicated submission, order history, address validation, and notification deep links. Use actual sandbox backend/provider paths where available; mocks do not prove a live integration.

Use golden/screenshot comparisons for key screens with controlled fonts/data/platform tolerances; inspect product fidelity and responsive layout manually. Run formatter, analyzer, relevant tests, and native release builds. Android APK/AAB and iOS archives must be produced only where the required toolchain/signing exists. If iOS cannot be built on this host, preserve configuration and provide the macOS CI/build path; do not claim it was built.

Create or maintain:

- `docs/build/FLUTTER_ARCHITECTURE.md`, `FLUTTER_BASELINE.md`, and `FLUTTER_PROGRESS.md`.
- `contracts/api/openapi.yaml`, examples, decisions, and compatibility notes.
- `docs/build/FLUTTER_BACKEND_HANDOFF.md`: exact endpoints, auth rules, DTO examples, unresolved decisions, fixture behavior, and required backend acceptance tests.
- `docs/build/MOBILE_PERFORMANCE.md`, `MOBILE_ACCESSIBILITY.md`, `MOBILE_RELEASE.md`, and `INTEGRATION_MATRIX.md`.
- `docs/build/OWNER_INPUTS.md`: confirmed/provisional prices, stock, shipping, policy, providers, permissions, and credentials required through secure configuration.
- `docs/build/NEXT_ACTION.md`: exact completed phase, pending blockers, last verification results, files changed, next executable steps, and commands.
- Runnable code, dependency lockfiles, environment examples without secrets, CI configuration, and verified build artifacts where supported.

The final report must distinguish implemented and verified, implemented but externally unverified, deliberately disabled pending merchant configuration, and optional future work. State actual checks and observed metrics. Complete all required customer journeys before describing the app as production-ready.

Start now: inspect the repository, establish the baseline and shared contract, ask only consequential business questions, and execute F0 onward.
