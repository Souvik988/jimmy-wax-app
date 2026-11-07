# Contract decisions

Status: PROVISIONAL (v0.1.0-draft, proposed by the Flutter session). The backend
session owns the implementation-aligned copy after handoff. Disagreements are
recorded here; nobody forks the schema.

| ID | Decision | Rationale |
| --- | --- | --- |
| D-01 | Base path `/v1`; additive changes only once an app version is released. | Released apps cannot be force-updated. |
| D-02 | Money = `{amountMinor:int, currency}`. No floats anywhere. Server decides rounding; the client displays server totals. | Existing code truncated paise (`~/ 100`). |
| D-03 | Opaque stable string IDs for products, variants, lines, orders, addresses, reviews. Names are display only. | Wishlist/reviews were keyed by product name. |
| D-04 | Cursor pagination (`limit` 1-50, `cursor`); deterministic sort with ID tie-break. | Bounded network behaviour on large catalogs/histories. |
| D-05 | Cart mutations require `If-Match: "<version>"`; stale versions return 409 `conflict`. | Prevents lost updates across devices. |
| D-06 | `POST /orders` and payment-attempt creation require `Idempotency-Key`, scoped per customer, bound to a request fingerprint. | Timeouts must never create a second order or charge. |
| D-07 | Guest merge: quantities add per variant, capped at `min(stock, maxPerOrder)`; out-of-stock lines are kept with `state` and a conflict entry, never silently dropped. Wishlist merge is a set union. | Deterministic, explainable merge. Mirrors `mergeGuestCart` in the app. |
| D-08 | Checkout quote is server-owned, versioned and expiring; order submission references `quoteId` + `quoteVersion`; otherwise 409 `quote_stale` with the current changes. | The customer must see price/shipping/stock changes before paying. |
| D-09 | Order `status` and `paymentStatus` are separate fields. COD orders carry `amountDueOnDelivery`. | Different lifecycles. |
| D-10 | Payment SDK callbacks are provisional. The app confirms only from `GET /payment-attempts/{id}` (server verified, webhook driven). | Prevents false success/failure on delayed or duplicated callbacks. |
| D-11 | Order lines are immutable snapshots (name, variant label, unit price, address) independent of the live catalog. | Old orders must not change when the catalog does. |
| D-12 | Review photos use `POST /uploads` to get a short-lived private target; only approved photos appear in public media. | No leakage of private uploads. |
| D-13 | Errors use one envelope: `code`, `message`, `correlationId`, optional `fields`, `retryAfterSeconds`, `details`. | Typed `ApiFailure` mapping in the app. |
| D-14 | Notification `route` values are validated against an app allow-list (`/orders/{id}`, `/products/{id}`); arbitrary URLs are never opened. | Deep-link / open-redirect safety. |
| D-15 | Marketing preferences default to `false`; no default opt-in. | Consent. |

## Open questions for the backend and owner
1. Online payment gateway (Razorpay, Cashfree, PayU...) determines the `PaymentAttempt.provider` fields.
2. Tax model: GST inclusive vs exclusive in displayed prices; `tax` is `0` until confirmed.
3. Return window and cancellation cut-offs that drive `permittedActions`.
4. Whether Supabase Auth remains the managed auth provider (assumed yes; its access token is the bearer token).
