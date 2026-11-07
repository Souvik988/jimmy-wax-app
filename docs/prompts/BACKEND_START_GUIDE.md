# JIMMY WAX — Express backend and Next.js admin session start guide

Use this guide in the session dedicated to Express.js commerce services, workers, and Next.js administration. Its partner is `FLUTTER_START_GUIDE.md`. The connection is defined in saved files rather than another session's chat history.

## 1. Prepare the session

Open the existing project folder:

```text
C:\Users\MSI\OneDrive\Desktop\jimmy&wax_app
```

Make these materials available:

- `docs/prompts/02_EXPRESS_BACKEND_NEXTJS_ADMIN_MASTER_PROMPT.md` and this guide.
- Existing backend architecture/local setup records, database migrations/seed/tests, and the current Flutter repository adapter.
- `contracts/api/openapi.yaml`, examples, decisions, and change log when available.
- `docs/build/FLUTTER_BACKEND_HANDOFF.md` and `FLUTTER_INTEGRATION_MATRIX.md` when the Flutter session produces them.
- Product/business requirements and approved brand assets needed by the administration surface.

The preferred start is after the Flutter session produces its initial contract and handoff. The backend session can begin its audit, migration planning, local stack, and infrastructure scaffolding earlier. If no contract exists, establish a provisional canonical one at the same path and document it; the Flutter session must then consume it. Do not create competing contracts.

If using another computer/copy, transfer the repository and handoff files with their directory structure. Provider/database credentials belong in secure configuration, not the handoff or chat.

## 2. Paste this kickoff instruction

```text
This session owns the JIMMY WAX / TWINKLE SHINE Express.js backend,
background workers, Next.js administration, and their infrastructure.

Read docs/prompts/BACKEND_START_GUIDE.md and
docs/prompts/02_EXPRESS_BACKEND_NEXTJS_ADMIN_MASTER_PROMPT.md in full.
Read docs/build/FLUTTER_BACKEND_HANDOFF.md and the canonical contract
at contracts/api/openapi.yaml if present, then execute the backend master prompt.

Audit the existing Supabase commerce foundation before changing it. Preserve
customer identity, data, ownership checks, order snapshots, and checkout gates.
Plan and verify one checkout authority so new Express logic cannot duplicate
the existing trigger's inventory changes.

Implement the contract with strict TypeScript, Express commerce/read APIs,
PostgreSQL transactions, secure managed-auth integration, durable idempotency,
inventory reservations, gateway/webhook reconciliation, async workflows,
shipping/notification adapters, and Next.js administration through Express APIs.
Verify security, concurrency, recovery, and the documented capacity profile.

A separate session owns Flutter. Own backend/ and backend-specific documents;
do not redesign mobile screens or refactor Flutter files in this session.
After the initial handoff, maintain the ONE canonical contract and record
compatible corrections in its decisions/change log. Preserve existing fields
needed by the app; document any unavoidable breaking change and transition.

Use BACKEND_NEXT_ACTION.md for your resume checkpoint. Produce
BACKEND_FLUTTER_HANDOFF.md with exact connection and verification details.
Ask only consequential missing business questions; continue independent
authorized work, and identify unconfigured live integrations precisely.
```

If the agent cannot read local files, paste the full backend master prompt after this kickoff and supply the corresponding project/contract files through that tool's supported mechanism.

## 3. Implement the same integration agreement

Use:

```text
contracts/api/openapi.yaml
contracts/api/CONTRACT_DECISIONS.md
contracts/api/CHANGELOG.md
contracts/api/examples/
```

Record version and SHA-256 hash, API implementation revision, and endpoint coverage. Match the Flutter contract's identifiers, money precision, pagination, errors, authentication, cart/quote versions, idempotency, and order/payment states. Add backend-supported corrections to the canonical contract, not a private parallel specification.

Use one public API origin with `/v1` routing to the appropriate services. Document the managed-auth provider/issuer/audience and allowed client configuration. Next.js administration calls authorized Express APIs; it does not become another commerce write authority.

Implement contract examples as meaningful integration fixtures and validate real responses. Fixture/provider simulators are development tools, not proof of live gateway or shipping integration. Preserve explicit merchant readiness gates.

## 4. Keep this session's outputs separate

Create or maintain:

| File | Purpose |
| --- | --- |
| `docs/build/BACKEND_PROGRESS.md` | Phases completed, evidence, remaining work |
| `docs/build/BACKEND_NEXT_ACTION.md` | Exact resume steps, commands, blockers |
| `docs/build/BACKEND_OWNER_INPUTS.md` | Merchant/provider/infrastructure requirements |
| `docs/build/BACKEND_INTEGRATION_MATRIX.md` | Endpoint/provider coverage and verification level |
| `docs/build/BACKEND_FLUTTER_HANDOFF.md` | Exact connection instructions for Flutter |

These role-specific checkpoints and input/matrix files take precedence over generic shared checkpoint names in the master prompt for separate-session execution. Retain all other architecture and verification requirements. Do not overwrite Flutter progress files. A shared `NEXT_ACTION.md`, if retained, should only point to both checkpoints.

The handoff must include:

- Contract version/hash and backend revision; implemented, disabled, and unsupported endpoints.
- Local/staging startup instructions, public API origin, health checks, environment variable names, and safe test-data setup.
- Auth/session expectations, public versus secret configuration, and exact error/state semantics.
- Cart merge/version behavior, quote expiry, supported payment methods, sandbox flow, pending-status lookup, and retry/idempotency rules.
- Test customer/admin setup, reset steps, seeded scenarios, and known integration limitations without credentials.
- Payment/shipping/notification verification level, migration/write-authority status, and meaningful security/concurrency/recovery/load results.
- Flutter changes required by recorded contract amendments, with examples and compatibility notes.

If both sessions use the same folder concurrently, backend owns `backend/` and backend infrastructure; Flutter owns mobile source/platform files. Backend may own database migration changes after the migration plan is established. Avoid concurrent edits to shared database/contract files. Separate copies must reconcile actual code, migrations, and contract changes before final testing.

## 5. Prepare and verify the final connection

Give the Flutter session `BACKEND_FLUTTER_HANDOFF.md` and the current contract/examples. Supply credentials through secure configuration. Then paste this instruction in the backend session:

```text
Prepare the delivered backend for Flutter integration and verify its side
of the connection. Read docs/build/FLUTTER_BACKEND_HANDOFF.md,
FLUTTER_INTEGRATION_MATRIX.md, your backend handoff/matrix, and the
current canonical OpenAPI contract.

Run the local/staging services in the authorized environment, verify every
supported mobile endpoint against the contract, and provide reproducible
test data for auth/cart merge, quotes, stock conflicts, COD where enabled,
payment pending/failure/recovery/success, history, and shipment events.

Verify customer ownership, exact money/totals, idempotent submissions,
server-confirmed payment status, and one checkout/inventory authority.
Fix backend defects identified by integration evidence. Document mobile-side
changes for the Flutter session without refactoring its files here.

Update BACKEND_FLUTTER_HANDOFF.md, BACKEND_INTEGRATION_MATRIX.md,
and BACKEND_NEXT_ACTION.md. Contribute tested backend revision, contract
hash, migration state, configured providers, test evidence, and remaining
blockers to docs/build/FINAL_INTEGRATION_REPORT.md, preserving the
Flutter section. Do not claim app-device journeys passed unless they ran.
```

The Flutter session completes real device/app-to-server journeys using its own connection instruction. Cross-reference those results in the final report. A passing API test alone does not prove native checkout, notification, or payment-SDK behavior.

The report must pair the app revision with the backend revision and contract hash, and distinguish staging integration from production readiness. Production activation requires confirmed merchant settings, configured providers, release/operations evidence, and actual authorization.
