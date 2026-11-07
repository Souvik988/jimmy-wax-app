# Flutter -> Backend handoff

**Contract:** `contracts/api/openapi.yaml` version `0.1.0-draft` (OpenAPI 3.0.3, PROVISIONAL)
**SHA-256:** `938b7c73b905cc7f3b5b63044f323cba361da9fe5564d8c034f6f89e08d455fc`
**Also read:** `contracts/api/CONTRACT_DECISIONS.md` (D-01..D-15), `CHANGELOG.md`, `examples/` (14 JSON files).
The backend session owns the implementation-aligned copy from here; record every change in the changelog and bump the hash in your handoff. Do not fork.

## What the app needs (summary; the YAML is authoritative)
- Base `/v1`; bearer = managed-auth access token (assumed Supabase Auth). Expired -> 401 `session_expired`.
- Money `{amountMinor, currency}`; IDs opaque; timestamps UTC; cursor pagination; one error envelope with `correlationId`.
- Cart: `If-Match` version, `/cart/merge` deterministic (D-07). Conflicts returned, never silent drops.
- Checkout: `POST /checkout/quotes` -> versioned expiring quote -> `POST /orders` with `Idempotency-Key` + `quoteId/version`. Stale -> 409 `quote_stale` with `details.changes`.
- Payments: SDK callback is provisional; app polls `GET /payment-attempts/{id}`; need retry eligibility (`retryAllowed`) and `reservationExpiresAt`.
- Orders: immutable line/address/price snapshots, `shipmentEvents`, `permittedActions` driving UI buttons.
- Reviews: verified-purchase 403, pending moderation, private upload target; approved photos public.
- Devices: `PUT /devices` rebinds token to the signed-in customer; `DELETE` on sign-out.

## Fixture behaviour (app side)
`PreviewStoreRepository` / `test/support/fake_store_repository.dart` are legacy fixtures (not contract-aligned). Contract-aligned fixture adapter is planned (F1 remainder) and will be selectable only with `ENABLE_PREVIEW_CATALOG=true` outside production.

## App configuration
`APP_ENV` (development|staging|production), `API_ORIGIN` (https required outside development), `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `ENABLE_PREVIEW_CATALOG`. No secrets.

## Implemented mobile routes (current, Navigator-based)
Splash, Home, Catalog, Product, Cart, Checkout (address/payment/review), Order success, Orders, Tracking, Wishlist, Search, Account, Addresses, Add address, Payment prefs, Notification prefs, Help, About, Care guide, Auth. Deep-link routes for notifications (`/orders/{id}`, `/products/{id}`) arrive with `go_router` in F2.

## Required error/payment states the UI will render
validation (field-level), unauthenticated/expired, stale quote, stock conflict, rate limited (Retry-After), idempotency conflict, payment pending/failed/cancelled/expired, COD confirmed (amount due), offline.

## Required backend acceptance tests (suggested)
1. Replay `POST /orders` with same key+body returns the same order; different body -> 409.
2. Quote older than `expiresAt` or with changed cart version is rejected `quote_stale`.
3. Merge: duplicate variants add, cap at stock, out-of-stock line preserved with conflict.
4. Customer A cannot read B's order/address/payment attempt (404).
5. Webhook delivered twice / before the SDK callback / never (poll recovers via provider fetch).
6. Order snapshot unchanged after price/name change in catalog.
7. Rate-limit returns `Retry-After` and `retryAfterSeconds`.

## Unresolved decisions
Gateway choice; tax model; return/cancel windows; whether Express reads Supabase Postgres or replaces it (single write authority per domain, no dual-write); COD limits.

## Test results (Flutter side, 2026-10-02)
`flutter analyze`: 11 info, 0 errors. `flutter test`: 25 passed. Not yet run against any backend.
