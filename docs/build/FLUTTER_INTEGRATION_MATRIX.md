# Flutter integration matrix

Levels: **unverified** < **fixture-tested** < **existing-adapter-tested** (Supabase adapter) < **staging-tested** (real Express staging). Fixtures never prove a live backend.

| Capability | Contract endpoint(s) | Current implementation | Level |
| --- | --- | --- | --- |
| Session / sign-in / out | `GET/DELETE /session` | Supabase Auth via adapter | existing-adapter (widget tests use fake repo: fixture-tested) |
| Profile, export, deletion | `/me`, `/me/export`, `/me/deletion` | none | unverified |
| Home content | `/home` | hard-coded campaigns + catalog | fixture-tested (UI only) |
| Catalog browse/search | `/products`, `/categories` | adapter loads all products; client search | existing-adapter (not paginated) |
| Product detail | `/products/{id}`, `/related` | adapter + local assets | existing-adapter |
| Care guides, policies | `/care-guides`, `/policies/{kind}` | local steps; policy setup screens | unverified |
| Cart | `/cart`, `/cart/lines`, `/cart/merge` | `replaceCart` (delete+insert); merge logic in `core/domain/cart.dart` | merge: unit-tested; server cart: unverified |
| Coupons | `/cart/coupon` | setup sheet only | unverified |
| Wishlist | `/wishlist*` | `replaceWishlist` keyed by ID at the adapter | existing-adapter |
| Addresses, serviceability | `/addresses*`, `/serviceability/{pin}` | adapter CRUD; no serviceability | existing-adapter / unverified |
| Quote | `/checkout/quotes` | none (client sums with `Money`, labelled provisional) | unverified |
| Order submit | `POST /orders` (Idempotency-Key) | trigger-based COD insert | existing-adapter (no idempotency) |
| Payments | `/orders/{id}/payment-attempts`, `/payment-attempts/{id}` | none | unverified |
| Order history/detail | `/orders`, `/orders/{id}` | latest order only | unverified |
| Order actions, invoice | `/orders/{id}/actions`, `/invoice` | none | unverified |
| Reviews + upload | `/products/{id}/reviews`, `/uploads`, `/reviews/{id}/reports` | adapter + private bucket | existing-adapter |
| Devices / notifications | `/devices`, `/notifications*` | none (in-app only) | unverified |
| Support | `/support/entry-points` | static help screen | unverified |

Cross-cutting unit-tested: money precision, guest merge, checkout state machine, error envelope mapping, config selection (25 tests incl. 9 original widget tests, 2026-10-02).
