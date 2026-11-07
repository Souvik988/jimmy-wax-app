# Prompt 2 — Build the Express.js commerce backend and Next.js administration

Copy this entire document into your development agent in the same repository used for Prompt 1. Read the Flutter handoff and shared contract, then implement and verify the backend in the phases below.

## Mission and execution agreement

Act as the principal backend architect, TypeScript/Express engineer, PostgreSQL engineer, security engineer, and reliability engineer for JIMMY WAX / TWINKLE SHINE. Build the backend and Next.js operator application needed by the existing Flutter customer app. Deliver maintainable production code, correct money/inventory/payment behavior, useful operational workflows, and demonstrated capacity under an explicitly defined workload.

The requested stack is Express.js for commerce APIs and Next.js for administration. Keep commerce rules and write authorization in Express-owned domain boundaries. Next.js may provide a browser-facing session/BFF layer and server-rendered admin UI; it must not create another implementation of order, payment, pricing, or inventory logic.

Default business scope: India-first, single merchant, INR, one initial fulfillment location, managed authentication, guest browsing/cart, authenticated checkout, merchant-selected online gateway, and optional policy-controlled COD. International currencies, marketplace sellers, subscriptions, loyalty, AI personalization, and multiple warehouses require an explicit scope decision; do not inflate the launch architecture with them.

Proceed through all phases without repeated routine confirmation requests. Ask early, consolidated questions for consequential missing business facts, and continue independent work. Make reversible engineering decisions with documented reasoning. Preserve work across context limits using a checkpoint. Do not present documentation, mock providers, or a successful build as proof that live payments, shipping, security, or capacity work.

Prepare deployment and migration artifacts completely. Public production launch, paid provisioning, and destructive production cutover depend on the owner's actual authorization and configured environment. Missing provider credentials are precise integration blockers, not reasons to leave unrelated implementation unfinished.

## 1. Audit, contract, and migration foundation

Use the existing project at `C:\Users\MSI\OneDrive\Desktop\jimmy&wax_app`, or locate its equivalent root. Read local instructions and:

- `docs/GOAL.md`, `docs/BACKEND_ARCHITECTURE.md`, `docs/LOCAL_BACKEND.md`.
- `lib/core/data/store_repository.dart` and the current Flutter app's actual consumption of its models.
- `supabase/migrations/20261001084352_jimmy_wax_commerce_core.sql`, `supabase/seed.sql`, and existing SQL tests.
- `docs/build/FLUTTER_BACKEND_HANDOFF.md`, `docs/build/INTEGRATION_MATRIX.md`, and Flutter build notes, when created.
- The canonical `contracts/api/openapi.yaml`, examples, contract decisions, and compatibility notes.
- The approved UI/asset records for any customer-visible content and admin media previews.

The current backend is Supabase Auth/PostgreSQL/Data API/Storage, not an existing Express microservice deployment. It already contains catalog/customer/order/review tables, RLS/grants, integer paisa, order snapshots, and an inventory-changing checkout trigger. Production fixtures have zero stock and disabled checkout. Treat the existing database and customer identity as assets to preserve, not disposable scaffold.

Write a migration ADR before introducing new checkout writes. Explicitly map current tables, foreign keys, `auth.users`, `auth.uid()`/JWT assumptions, policies, trigger behavior, storage paths, identifiers, and customer records. State who owns each domain before, during, and after migration.

Choose one checkout authority at every step. If temporarily retaining the existing trigger path, propagate an authenticated user context correctly and do not also decrement stock in Express. If replacing it with an Express transaction, intentionally disable/replace the old path at cutover, revoke legacy direct client writes, and verify that inventory is affected exactly once. Already released clients must receive a compatible transition or a clear supported-version policy.

A privileged PostgreSQL connection can bypass RLS and does not automatically carry `auth.uid()`. Specify verified actor propagation, application ownership checks, least-privilege database roles, and request/transaction context. Never trust a `userId`, admin flag, or role supplied by the client. If relying on transaction-local claims/RLS, set them inside the transaction and prove they cannot leak through the connection pool. Do not acquire admin/service-role credentials merely to bypass a permission issue.

Preserve checkout-disabled and unconfirmed-policy gates until actual prices, inventory, shipping, COD rules, and merchant policies are confirmed. Implement tooling for confirmation; do not replace missing facts with plausible commerce values.

## 2. Skills and reference discipline

Use relevant available skills: `supabase:supabase` for retained Supabase products and migration; `supabase:supabase-postgres-best-practices` for schema/query/pool review; `vercel:nextjs` for Next.js structure; `frontend-design` and `ui-ux-pro-max` for usable branded administration; `vercel:react-best-practices` or `vercel-react-best-practices` after React edits; `shadcn-ui` or `vercel:shadcn` if selecting those accessible admin primitives. Use browser verification/audit tools for the web admin where available.

Use Vercel deployment/environment/observability skills only if that hosting platform is actually selected. Optional skills should not force unrelated cloud products, a new database, unnecessary asset generation, or a switch away from Express. If an optional skill is absent, use official documentation and record the fallback. Verify stable runtime/package compatibility and commit the package-manager lockfile.

Read relevant current official sources, including [Express security](https://expressjs.com/en/advanced/best-practice-security/), [Express performance/reliability](https://expressjs.com/en/advanced/best-practice-performance/), [Next.js BFF boundaries](https://nextjs.org/docs/app/guides/backend-for-frontend), [PostgreSQL locking](https://www.postgresql.org/docs/current/explicit-locking.html), and [Supabase database access](https://supabase.com/docs/guides/database/connecting-to-postgres). Proposed targets and topology below are project decisions, not provider capacity guarantees.

## 3. Stack and deployment boundaries

Default stack:

| Responsibility | Choice |
| --- | --- |
| Backend runtime | Supported Node.js LTS, TypeScript strict mode, stable Express |
| API contract | OpenAPI version supported by the chosen Dart/TypeScript tooling; REST `/v1`; schema validation with Zod or an equivalent single consistent approach |
| Durable system of record | PostgreSQL, retaining the existing managed Supabase PostgreSQL initially when appropriate |
| Typed data access | Drizzle with explicit SQL for transactional/concurrency-sensitive paths; document any justified alternative |
| Migration authority | One tracked SQL migration workflow, preserving the existing migration ledger; no competing ORM auto-sync |
| Authentication | Retain Supabase Auth initially behind a documented identity boundary unless the owner selects a migration |
| Cache/rate limits | Redis; never the authoritative store for money, stock, or order state |
| Background jobs | BullMQ with durable database outbox/inbox and idempotent handlers |
| Media | Existing managed storage or S3-compatible storage plus CDN, public approved media separated from private uploads/invoices |
| Search | PostgreSQL search/indexed browse initially; extract a search service only when catalog size/query needs or measured load justify it |
| Administration | Next.js App Router, TypeScript, accessible UI primitives, server-side session boundary |
| Telemetry | Structured redacted logs, OpenTelemetry traces/metrics, error tracking, dashboards and actionable alerts |
| Packaging | pnpm workspace, containerized APIs/workers/admin, reproducible local development and CI |
| Infrastructure | Declarative infrastructure; managed regional HA database/cache, stateless API replicas, object storage/CDN, controlled rollout |

Preserve the Flutter project at root. Use a backend workspace such as:

```text
backend/
  apps/
    commerce-api/       # Express: authoritative commerce/customer writes
    experience-api/     # Express: cacheable shopping/content read APIs
    workers/            # domain-scoped jobs, reconciliation, projections
    admin/              # Next.js operator application
  packages/
    commerce-domain/   # aggregates and transaction orchestration
    contracts/         # TS bindings to root canonical OpenAPI
    database/          # typed schema/access; migration integration
    integrations/      # payment, shipping, auth, storage, notifications
    observability/
    config/
    test-support/
  infrastructure/
contracts/api/          # shared with Flutter, one canonical specification
docs/build/
```

Explain these boundaries in an ADR. The commerce API owns authoritative catalog/prices, cart, inventory, checkout, orders, and payment coordination. The experience API serves public shopping reads from authorized read models/views and caches; it cannot write commerce tables. Workers use domain-specific permissions and handlers. Keep the read model rebuildable from durable facts/events.

Start with the commerce API and workers. Add independently scalable experience deployment for the agreed scale profile; preserve a shared domain boundary only where explicitly intentional. Do not claim that processes sharing arbitrary table writes are independent microservices.

Keep price validation, promotion consumption, stock reservation, and order snapshot creation within one transaction boundary initially. Notifications, approved-media processing, search projections, and analytics are suitable asynchronous boundaries. Extract additional services only with documented ownership, independent scaling/deployment value, and tested failure semantics. An ADR must specify the extraction trigger, data owner, contract, consistency model, failure handling, and operational cost. Do not deploy dozens of services or multiple message brokers merely to sound advanced.

Use [Drizzle documentation](https://orm.drizzle.team/docs/overview) and [BullMQ documentation](https://docs.bullmq.io/) to verify actual supported behavior. Queue retries do not remove the need for durable business idempotency.

## 4. Shared API contract and client compatibility

Read and implement `contracts/api/openapi.yaml` from Prompt 1. If absent, establish it first. Select supported generator/schema tooling rather than assuming the newest spec works everywhere. Validate request/response examples and run contract checks in both projects.

All endpoints need explicit authentication, ownership, permission, validation, rate-limit, error, idempotency, and caching semantics. IDs are stable strings; timestamps are UTC ISO strings; money is integer minor units plus currency. Represent large monetary values within safe cross-language ranges or use documented string serialization, and enforce limits. Use explicit enums and nullable behavior.

Use one configured public API origin, routing `/v1` requests to the appropriate commerce/read deployment behind the edge. Use bounded cursor pagination with deterministic tie-breakers. Whitelist filtering/sorting, cap page size and query cost, and document search behavior. Errors must contain a stable code, safe message, request ID, optional field errors, and documented retryability. Include clear codes for quote expiry, cart version conflict, unavailable items, stock shortage, unsupported payment method, serviceability failure, policy not configured, unauthorized action, and duplicate request mismatch.

Suggested route families, to reconcile with the existing canonical contract rather than duplicating it:

| Area | Routes/capabilities |
| --- | --- |
| Experience | `GET /v1/home`, `/categories`, `/products`, `/products/{id}`, `/search`, `/content/{slug}`, `/store-settings` |
| Customer | `GET/PATCH /v1/me`, address CRUD, preferences, consent, deletion/export requests |
| Cart | `GET /v1/cart`, line mutations, `POST /v1/cart/merge`, version/conflict rules |
| Wishlist | Paginated read and idempotent add/remove by stable product/variant ID |
| Delivery | Address/PIN serviceability and delivery-options query |
| Checkout | `POST /v1/checkout/quotes`, `POST /v1/orders` with documented idempotency |
| Payment | Order payment-attempt creation/query; verified status; allowed retry behavior |
| Orders | Paginated history/detail, shipment events, cancellation, return request, refund progress, invoice access |
| Reviews | Approved paginated reads, eligible creation, moderation status, signed upload initiation/finalization |
| Engagement | Device registrations, notifications/preferences, support entry points |
| Operator | `/v1/admin/...` with permission checks for every action and resource |
| Webhooks | Dedicated provider endpoints with raw-body signature verification and durable intake |

Clients never supply trusted payable totals, stock, role, fulfillment state, or verified payment status. They supply purchase intent and authorized identifiers. Backward-compatible contract changes must update examples, generated bindings, fixtures, and integration tests together.

## 5. Data model and database engineering

Reuse current IDs/data and extend the schema deliberately. Model customers/profiles, addresses, categories/products/variants/media, price/promotion rules, inventory positions and movement ledger, reservations, cart/cart lines, wishlists, checkout quotes, orders/order-line snapshots, payment attempts/provider events, refunds/refund lines, shipments/events, returns, reviews/media/moderation, notifications/preferences/devices, admin permissions, audit records, idempotency records, and outbox/inbox records.

Separate catalog identity from variants, sellable stock, media, and price history. Orders preserve immutable product title/SKU/variant/price/discount/tax/quantity/address snapshots and calculation-rule versions. Product edits, deletions, address changes, or campaign changes cannot rewrite purchase history. Define order foreign-key/deletion behavior explicitly so deleting a saved address cannot delete or corrupt historical orders; retain the immutable purchase address independently.

Use exact money representations with explicit rounding and discount allocation rules. Reconcile subtotal, discounts, taxable base, taxes, shipping, and total. Partial refunds require deterministic line-level allocations and cannot exceed captured refundable amounts. Determine India tax/GST/invoice rules from the merchant's actual registration and professional confirmation; do not invent tax rates or legal copy.

Implement constraints, foreign keys, uniqueness, valid status transitions, version fields, and indexes matched to real query plans. Test `EXPLAIN (ANALYZE, BUFFERS)` on realistic synthetic data. Fix N+1 reads and unbounded scans; do not add every possible index blindly. Consider partitioning append-heavy events/history only when retention/size/maintenance evidence warrants it. Archive according to confirmed business/privacy retention rules.

Define a global database connection budget across maximum API/worker replicas, pooler connections, admin/migration capacity, and failover headroom. Use pooling compatible with transaction-local context and prepared statements. Set query/lock/transaction timeouts and short lock scopes. Never hold row locks while calling payment, shipping, email, or other network providers.

Maintain one migration authority. If retaining Supabase migration tooling, use its current supported workflow and existing history; Drizzle is not a second schema-sync engine. Provide forward-compatible expand/migrate/contract changes, backfills with checkpoints, staging verification, and a rollback/restore strategy. Do not assume every schema change is safely reversible.

## 6. Identity, customer state, and security

Retain managed authentication initially. Verify token signature and permitted algorithm, issuer, audience, expiry, and subject using the provider's supported mechanism. Cache signing keys safely and handle rotation. Do not authorize from unverified decoded claims. Enforce customer ownership in every repository/API path, including nested order/payment/shipment/media IDs.

Distinguish anonymous browsing, guest cart identity, authenticated customer, support agent, catalog operator, fulfillment operator, finance operator, and administrator. Guest cart references must be unguessable and protected; merging requires ownership and a deterministic quantity/conflict policy.

Use admin MFA/step-up authentication for sensitive operations, server-controlled permissions, and a revocation-aware authorization policy. User-editable profile metadata cannot grant a role. Apply least privilege to database/storage/internal service credentials. Internal calls use trusted workload identity and explicit permission scopes rather than arbitrary forwarded headers.

Next.js browser sessions use secure, HTTP-only cookies with appropriate SameSite behavior, origin/CSRF protections for mutations, and supported server-side auth integration. Avoid persistent browser storage for privileged bearer tokens. Enforce permissions on Express even when Next.js hides the button.

Validate inputs at the boundary, use parameterized queries, limit body/upload sizes, set deliberate CORS/security headers, sanitize rendered user content, and restrict outbound URLs to prevent SSRF. Bound expensive search/export endpoints. Rate-limit OTP/auth, cart merge, checkout, coupon use, upload, and admin mutation separately; public browsing should not share a tiny checkout quota. Configure trusted proxy handling safely.

Secrets come from a secret manager or environment injection, never Git, Flutter, browser bundles, logs, or example files. Encrypt transport/storage through the selected infrastructure and restrict network access. Record meaningful audit events without logging tokens, full payment data, or excessive personal data. Provide account deletion/export and retention jobs with legal retention exceptions defined by the merchant.

Add dependency/vulnerability scanning, secret scanning, secure CI permissions, and actionable remediation. Protect review uploads with type/magic-byte validation, dimensions/size limits, metadata stripping and quarantine/moderation. Publish only approved derivatives; private uploads and invoices need customer/role authorization and short-lived access.

## 7. Checkout, inventory, and payment correctness

Write invariants and separate order/payment/reservation/shipment/refund state machines before implementing them. Document valid transitions and who can initiate each one.

### Quote and order transaction

1. Validate identity, address ownership, serviceability, merchant readiness, supported payment method, cart version, every requested variant, purchase limits, and coupon eligibility. Unavailable cart lines require explicit conflict handling; never silently purchase a valid subset.
2. Produce a server-calculated quote containing exact money breakdown, immutable line intent, cart/price/rule versions, allowed delivery/payment options, expiry, and totals. Quotes do not imply stock is reserved unless the contract explicitly says so.
3. On submission, enforce durable customer/operation-scoped idempotency, quote/cart validity, and current stock. In one short PostgreSQL transaction, lock/check stock in deterministic variant order or use correct conditional updates; reserve stock; consume limited promotion usage; snapshot order lines/address/totals; persist the order/payment operation and outbox events.
4. Consume only the submitted cart version/line snapshot. Items added concurrently must survive. Concurrent requests must receive an explicit conflict or equivalent documented merge behavior.
5. Release the transaction before external provider calls. Do not clear or consume the same cart twice, decrement stock twice, oversell, or accept an order without its durable business state.

Reservation expiry is a durable database transition with exactly one release effect. A Redis TTL or a delayed job alone is not the inventory authority. Specify reservation TTLs, payment windows, partial-stock policy, cancellation release, COD stock commitment, return receipt/restocking, and admin stock-adjustment semantics. Track a reconciliation-friendly inventory movement ledger.

### Durable idempotency

Store key scope, request hash, operation state, original result/reference, creation/expiry, and safe retention. Retention must cover supported client retry, webhook, and reconciliation windows; preserve sufficient uniqueness/tombstone information so cleanup cannot recreate a previously completed purchase intent. Serialize simultaneous duplicate requests. Same key and same intent returns the original operation; same key with changed intent yields a conflict. Handle an in-progress original request and timeout after commit. Do not cache idempotency only in process memory/Redis.

Map provider idempotency according to the selected gateway's actual capabilities. If order/payment creation times out after the provider might have accepted it, reconcile by durable provider reference before creating another attempt. Never promise blanket exactly-once distributed execution; implement at-least-once delivery with idempotent business effects.

### Gateway and webhook flow

Create a `PaymentGateway` adapter for provider order/intent creation, status lookup, supported capture/void/refund operations, and webhook verification. India-first default candidate is Razorpay, subject to merchant selection/availability; do not force a provider or pretend credentials exist. Implement provider sandbox and a deterministic local test adapter, with production unsupported methods visibly disabled until configured.

Persist local payment intent/reference before external UI or uncertain network calls. Keep multiple attempts explicit and prevent unsafe simultaneous attempts for the same payable balance. The backend verifies amount, currency, merchant account, local order mapping, provider identity, and definitive status. Authorization alone is not capture or paid status: fulfillment requires provider-confirmed successful funds collection under the selected method's semantics, or an approved COD workflow. A Flutter callback or redirect never establishes paid state.

Verify webhook signatures against raw request bytes using the provider's official scheme and replay protections where supported. Persist verified event intake durably before acknowledging; acknowledge only when recoverable processing is guaranteed. Deduplicate event delivery and business effects, handle reordered events, and preserve a safe audit trail. Consult the selected provider's [Razorpay webhook guidance](https://razorpay.com/docs/webhooks/best-practices/) or equivalent official documentation.

Reconcile pending/unknown attempts and missing webhooks using provider status lookup. A delayed captured payment after expiry/cancellation or loss of stock enters a defined exception/refund workflow; it must not silently fulfill nonexistent inventory. Capture/refund operations and reconciliation jobs require independent durable idempotency and bounded retries.

COD has due/collected/failed/remitted states and eligibility rules. An order confirmation does not assert collected payment. Implement merchant-approved cancellation, partial cancellation/refunds, failed delivery, return receipt/inspection, and restocking rules. Do not refund twice or refund more than captured/refundable value.

## 8. Async workflows and business integrations

Write domain changes and outbox records atomically. Publish asynchronously, with claim/lease recovery, observable lag, bounded batch size, and no data loss when Redis/queue is down. Successful enqueue is not business completion. Persist pending operation state and reconcile/replay unfinished work after Redis loss/rebuild, including operations previously marked dispatched. Consumers keep inbox/deduplication records and transactionally commit effects. A worker crash after commit but before acknowledgment must not repeat fulfillment, refunds, or customer messaging improperly.

Include exponential backoff/jitter, bounded attempts, dead-letter handling, operator inspection/replay, ordering/version checks where needed, and a rebuildable projection path. Partition retries so a poisoned item does not block all work. Keep cache and job Redis failure domains/configurations deliberate; durable job queues must not use an eviction policy intended for disposable cache entries.

Integrate shipping through an adapter supporting actual serviceability, fees/ETA, shipment creation, labels, tracking, cancellation where supported, and webhook/poll reconciliation. Implement one chosen provider after confirmation. Store provider references and normalized shipment events; do not make up tracking updates. Keep fulfillment creation idempotent and gated by order/payment/COD policy.

Provide transactional notifications through configured email/SMS/push adapters, per-channel preferences/consent, device token hygiene, retry/suppression behavior, and delivery status. Marketing is a separate consented workflow. Never expose private order/address data in notification payloads unnecessarily.

Implement moderation for verified-purchase reviews/photos, care-guide and campaign content management, approved legal/policy content versions, support access, and secure invoices. Optional recommendation/search/analytics projections must fail gracefully without blocking checkout.

Keep payment, notification, shipping, and media providers replaceable through narrow interfaces, not one abstraction that erases their different semantics. Define timeout and circuit-breaker behavior for each dependency.

## 9. Next.js operator application

Build an actual usable admin surface with JIMMY WAX brand cues and information-dense accessible tables/forms. Preserve clarity over decorative product-site animation. Use the Express APIs; no direct browser database/service-role access and no duplicated commerce rules.

Required workflows:

- Secure login, MFA/permissions, session expiry, and readable denied-access states.
- Product/variant/media editing, approved pricing/MRP, categories, publication, and campaign/care content.
- Inventory availability/reservations/movements, stock adjustments with reason, low-stock alerts, and protected concurrent updates.
- Searchable/filterable/paginated orders, immutable detail snapshots, packing/fulfillment, shipment creation and tracking.
- Payment attempts, pending reconciliation exceptions, permitted refunds, return inspection/restocking, and COD collection/remittance status.
- Coupons/promotions with real eligibility and usage limits; no fabricated campaign performance.
- Customer support views with scoped access/redaction, approved notification templates/preferences, review/media moderation.
- Merchant settings for shipping, serviceability, gateway readiness, legal/policy versions, and explicit checkout activation prerequisites.
- Dashboard metrics derived from real data, clear definitions/timezone/currency, audit trail, queue/dead-letter visibility, and safe operational replay tools.

Require appropriate confirmation/reason for financial, destructive, or irreversible admin actions. Enforce optimistic concurrency on edited entities and permissions again on the backend. Audit actor, action, resource, reason, timestamp, request ID, and safe before/after changes. Exports are authorized, bounded/background jobs with short-lived download access.

Test operator workflows in a real browser, including access denial, error recovery, narrow layouts, keyboard navigation, large data sets, and accidental duplicate submissions.

## 10. Capacity definition and measurable targets

Treat the following as a provisional test profile, not demonstrated capacity or a purchase recommendation:

| Dimension | Initial engineering assumption |
| --- | --- |
| Registered accounts | 1,000,000 synthetic customers |
| Daily active customers | 100,000 |
| Peak active sessions | 10,000 |
| Session activity | Average one API request per 20 seconds: approximately 500 requests/second |
| Sustained test | 500 requests/second for 30 minutes |
| Burst test | 2,000 requests/second for 10 minutes |
| Soak test | 200 requests/second for 4 hours |
| Request mix | 80% shopping reads, 15% cart/account writes, 5% checkout-related requests |
| Data shape | Actual launch catalog plus scale scenarios; 5,000,000 historical orders with realistic line counts and skew |
| Media | Separate CDN/object-storage load and cost measurements |

The checkout fraction is requests in checkout journeys, not completed orders per second. Also measure completed-order throughput and provider limits explicitly. If the owner means one million concurrent users, stop treating this profile as sufficient and prepare a substantially different capacity/cost plan.

Proposed initial gates under the named baseline test environment:

- API p95 public catalog reads at most 300 ms, ordinary database writes at most 600 ms, and local checkout orchestration at most 1 second.
- Record p50/p95/p99, throughput, errors, database waits, event-loop delay, CPU/memory, queue lag, and full customer-visible latency. Provider/network latency is reported separately as well as in end-to-end journeys.
- Unexpected server failures below 0.1%, with expected validation/rate-limit/conflict outcomes categorized separately. Report offered, admitted, and successful request rates plus dropped load-generator iterations. Saturation-driven 429/503 responses count against capacity acceptance; throttling away the agreed legitimate workload is not a passing result.
- Burst backlog drains to baseline within a defined recovery window without lost durable work; set and justify that window from baseline measurements.
- Healthy capacity with one API replica unavailable and a clear failover/degradation policy.
- A 99.9% monthly availability SLO and error-budget reporting, evidenced through telemetry after launch rather than asserted by architecture diagrams.

Build arrival-rate load tests, not only closed-loop virtual-user tests that hide overload. Use [k6 workload guidance](https://grafana.com/docs/k6/latest/using-k6/scenarios/concepts/open-vs-closed/) and record the generator's own limits. Repeat representative tests with warm/cold caches, slow providers, hot SKUs, concurrent admin changes, and a missing replica. Large-account tests and hot-stock contention tests answer different capacity questions.

An illustrative benchmark starting configuration is three API replicas with 2 vCPU/4 GiB each, two worker replicas, managed HA PostgreSQL around 8 vCPU/32 GiB, and managed Redis sized from actual cache/queue data. This is only a candidate test environment. Document actual resources, pool limits, autoscale ceilings, bottlenecks, estimated and observed cost; resize from evidence. Do not provision paid capacity automatically or claim these resources are sufficient.

Use stateless replicas, CDN for approved media/public content, explicit public/private cache policies, cache stampede protection, bounded queues, connection budgets, read models/replicas where consistency permits, and backpressure. Fresh inventory, quotes, idempotency, and payments remain authoritative on the write path. Caches/search are allowed to be stale only within a stated freshness policy.

For the four-product launch catalog, sophisticated distributed search is optional. If contention concentrates on a few variants, adding API replicas alone will not remove stock-row contention. Measure that bottleneck and design a proven reservation strategy before proposing sharding or more services.

## 11. Observability, infrastructure, and operations

Trace HTTP requests through transaction, outbox, provider, and job boundaries using correlation/trace IDs. Redact personal/payment/session data. Publish dashboards for API latency/errors/saturation, database waits/connections, reservation/payment anomalies, webhook age, outbox/queue lag, stock reconciliation, and checkout conversion with clearly defined metrics.

Use low-cardinality metric labels; do not label metrics by user or order ID. Define actionable alerts, owners, runbooks, and escalation paths. Keep live readiness and liveness meaningful; startup/migration failures must surface clearly. Drain requests/jobs during deployment, handle termination signals, and finish or safely reclaim in-progress work.

Provide local development with the existing Supabase local stack when retained, Redis, mock/sandbox integrations, and object storage/email development stand-ins where useful. A fresh checkout should run through documented commands. CI needs formatting/type checks, meaningful unit/integration/contract tests, migration checks, container builds, security scans, and admin journey verification.

Prepare production infrastructure as code, with separate dev/staging/prod configuration and secrets, private database/cache connectivity, HTTPS, WAF/rate controls where justified, rollbackable application releases, and region selection based on users and database/provider latency. Co-locate core services and the retained database; do not introduce cross-region checkout dependencies casually.

A managed container platform such as ECS/Fargate is a reasonable default deployment candidate; Kubernetes is optional when the operating team's requirements justify its cost. Next.js can deploy separately as a supported container or to selected hosting. The topology must be deployable, not tied to speculative infrastructure assumptions.

Configure backup/PITR capability supported by the selected database, storage retention, and restore drills. Provisional disaster-recovery targets are RPO no worse than 5 minutes and RTO no worse than 60 minutes, subject to provider capability/budget confirmation. Measure actual restore results and state limitations. Back up business records and referenced objects consistently enough for recovery; a checkbox labeled backups is insufficient.

Keep schema changes compatible with running app versions, validate before/after migrations, use canary/staged rollout, and provide feature flags/kill switches for checkout, individual gateways, COD, and optional integrations. Application rollback must not assume the database can be rolled backward safely.

## 12. Required correctness and failure tests

Use meaningful behavior tests and realistic integration databases. At minimum verify:

- Ownership/IDOR isolation for customer profiles, addresses, carts, orders, attempts, reviews, uploads, invoices, and returns; every admin permission boundary.
- Money precision, promotion limits/allocation, server quote expiry, stale cart/version handling, address snapshots, and immutable order history.
- 100 concurrent customers competing for the final unit: no overselling and exactly the intended successful allocation.
- Simultaneous duplicate checkout keys, changed payload with reused key, lost response after commit, and retry returning the original result.
- Provider creation/capture timeout, duplicated/reordered/missing webhooks, app callback forgery, amount/currency mismatch, and unauthorized provider references.
- Payment capture racing reservation expiry/cancellation; defined refund/exception behavior and no double fulfillment.
- Worker crash after business commit and before acknowledgment, outbox publish failure, poisoned event, dead-letter replay, queue outage, and cache outage.
- Cancellation/refund/return/stock adjustment races, partial refunds, no over-refund, and correct restocking policy.
- Database failover/pool exhaustion, replica loss, deployment drain, and restore drill behavior.
- Approved public review media delivery without leaking pending/private objects.
- Contract-compatible Flutter sandbox journeys and real admin workflows.

Assert business invariants from durable data, not only HTTP status codes. Existing pgTAP table/grant/seed checks are useful but do not prove transactional checkout, concurrency, provider correctness, or production access isolation.

## 13. Phases, deliverables, and final gate

| Phase | Deliverable and acceptance gate |
| --- | --- |
| B0 — Audit | Existing authority/data/auth map, merchant input list, migration ADR, current security/checkout baseline |
| B1 — Foundation | TypeScript workspace, config/logging, canonical contract, local stack, migrations and CI; runnable health checks |
| B2 — Identity and shopping | Auth/ownership/permissions, profile/address/cart/wishlist/catalog/content APIs, versioned mutations, pagination, fixture parity |
| B3 — Transactional commerce | Server quotes, inventory ledger/reservations, idempotent order transaction, gateway sandbox/webhooks/reconciliation, COD rules, concurrency tests |
| B4 — Operations | Outbox/inbox/jobs, shipment integration, refunds/returns/invoices, moderation/media, notifications, policy/content management |
| B5 — Administration | Real Next.js workflows through Express, permission/audit/error-state browser checks, merchant readiness activation tooling |
| B6 — Reliability and capacity | Load/failure/security/query tests, measured sizing/cost/SLO report, explicit bottlenecks, recovery/runbooks |
| B7 — Integration and release | Flutter staging journeys, migration/cutover verification, deploy artifacts, restore/rollback evidence, owner input/authorization blockers stated accurately |

Keep progress/decisions in files. Continue independent work when a dependency blocks one integration, but do not mark the blocked requirement complete.

Deliver:

- Working Express APIs, domain modules, workers, Next.js admin, adapters, migrations, tests, and reproducible local setup.
- Canonical OpenAPI and examples, generated/validated TS bindings, Dart compatibility evidence, contract version/hash, and integration matrix.
- `docs/build/BACKEND_BASELINE.md`, `BACKEND_ARCHITECTURE.md`, domain/service ADRs, data model, and state-machine diagrams.
- `docs/build/MIGRATION_PLAN.md`, including one-authority checkout cutover, auth/RLS strategy, data validation, and supported-client transition.
- `docs/build/BACKEND_PROGRESS.md`, `OWNER_INPUTS.md`, and `NEXT_ACTION.md` with exact remaining work and verification results.
- `docs/build/CAPACITY_REPORT.md`, `SECURITY_REVIEW.md`, `OPERATIONS_RUNBOOK.md`, `DISASTER_RECOVERY.md`, and `PRODUCTION_READINESS.md`.
- Environment examples without secrets, package lockfile, CI/CD, containers, infrastructure definitions, observability configuration, and deploy/rollback instructions.

Only describe the system as production-ready when customer/admin journeys, authorization, payment/inventory invariants, migration, operational recovery, and the agreed load profile have passed relevant verification. Report measured outcomes, actual infrastructure, configured integrations, disabled features, and precise external blockers. Do not substitute claims of “enterprise” or “million-user ready” for evidence.

Start now: audit the existing backend and Flutter handoff, establish migration/contract decisions, ask only consequential merchant questions, and execute B0 onward.
