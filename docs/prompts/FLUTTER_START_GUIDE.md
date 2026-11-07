# JIMMY WAX — Flutter session start guide

Use this guide in the session dedicated to the Flutter customer application. Its partner is `BACKEND_START_GUIDE.md`. The two sessions communicate through saved contracts and handoff files; they do not need each other's chat history.

## 1. Prepare the session

Open the existing project folder:

```text
C:\Users\MSI\OneDrive\Desktop\jimmy&wax_app
```

Make these materials available to the session:

- `docs/prompts/01_FLUTTER_APPLICATION_MASTER_PROMPT.md` and this guide.
- The existing Flutter source, native Android/iOS projects, dependency files, and tests.
- `docs/GOAL.md`, UI/asset/QA records, and backend architecture/local setup records.
- The approved assets under `assets/runtime/`, originals under `assets/master/`, supplied photographs, and `master_ui_pack/`.
- Existing database migrations and seed for understanding current models and integration behavior.
- `contracts/api/` and any backend handoff if they already exist.

Use the saved project rather than starting a generic Flutter replacement. If using another computer, transfer these files with their directory structure. Credentials belong in secure configuration, not pasted prompts.

## 2. Paste this kickoff instruction

```text
This session owns the JIMMY WAX / TWINKLE SHINE Flutter customer application.

Read docs/prompts/FLUTTER_START_GUIDE.md and
docs/prompts/01_FLUTTER_APPLICATION_MASTER_PROMPT.md in full, then execute
the Flutter master prompt against this existing project.

Preserve the approved premium UI, authentic product assets, and existing
working behavior. Audit first, then implement the phased Flutter architecture,
customer journeys, API adapters, accessibility, resilience, device performance,
tests, and native release configuration.

A separate session will build Express.js APIs and Next.js administration.
Create or consume ONE canonical contract at contracts/api/openapi.yaml.
Prepare the backend handoff as soon as the first contract is coherent;
do not wait for every screen to be finished before producing it.

Keep Flutter work moving using explicit contract-compatible development
fixtures or the existing adapter where appropriate. Track each integration
as fixture-tested, existing-adapter-tested, staging-tested, or unverified.
Never silently use fixtures in production or claim they prove a live backend.

Own Flutter files and Flutter-specific documentation. Do not build the new
Express/Next.js stack or change live checkout/inventory authority in this
session. Use FLUTTER_NEXT_ACTION.md for your resume checkpoint, and write
FLUTTER_BACKEND_HANDOFF.md for the backend session.

Ask only consequential missing business questions; continue independent
authorized work. Complete every achievable phase, record external blockers
precisely, and resume final integration when the backend handoff arrives.
```

If the agent cannot read local files, paste the full Flutter master prompt after this kickoff and supply the project files through that tool's supported mechanism.

## 3. Establish the connection before implementation diverges

The Flutter session proposes the first contract if none exists. Use these shared paths:

```text
contracts/api/openapi.yaml
contracts/api/CONTRACT_DECISIONS.md
contracts/api/CHANGELOG.md
contracts/api/examples/
```

Record the contract version and SHA-256 hash in the handoff. Specify authentication, stable IDs, integer minor-unit money/currency, timestamps, pagination, errors, cart versions, quotes, order/payment states, and idempotency. Include examples for failures the UI needs to display.

Once handed over, the backend session maintains the implementation-aligned contract and records changes. The Flutter session consumes that version. Route disagreements through the decisions/change log; do not silently create another schema. If a backend contract already exists, consume it instead of replacing it.

Suggested sequence: finish Flutter audit and the initial contract → hand those files to the backend session → continue Flutter implementation independently → connect and verify against the delivered backend.

## 4. Keep this session's outputs separate

Create or maintain:

| File | Purpose |
| --- | --- |
| `docs/build/FLUTTER_PROGRESS.md` | Phases completed, evidence, remaining work |
| `docs/build/FLUTTER_NEXT_ACTION.md` | Exact resume steps, commands, blockers |
| `docs/build/FLUTTER_OWNER_INPUTS.md` | Flutter-specific missing decisions/configuration |
| `docs/build/FLUTTER_INTEGRATION_MATRIX.md` | Feature/endpoint coverage and verification level |
| `docs/build/FLUTTER_BACKEND_HANDOFF.md` | Backend requirements and connection details |

For separate sessions, these role-specific checkpoints and input/matrix files take precedence over the generic shared checkpoint names in the master prompt. Keep the master prompt's other architecture and verification requirements. Do not overwrite the backend session's progress files. A shared `NEXT_ACTION.md`, if retained, should only point to the two role-specific checkpoints.

The handoff must include contract version/hash, endpoint and model requirements, auth expectations, fixture scenarios, implemented mobile routes, required error/payment states, test results, and unresolved decisions. Provide app configuration variable names and supported environments. Do not include secrets.

If both sessions use the same folder concurrently, Flutter owns `lib/`, Flutter dependency/test files, and mobile platform directories; backend owns `backend/` and its infrastructure. Avoid concurrent edits to shared contract or database files. If sessions use separate copies, transfer complete handoff/contract changes and reconcile them before integration; copied chat summaries are insufficient.

## 5. Connect when the backend is ready

Give this session the backend's `docs/build/BACKEND_FLUTTER_HANDOFF.md`, current canonical contract/examples, and staging configuration through secure configuration. Then paste:

```text
Connect the Flutter application to the backend delivered by the backend session.
Read docs/build/BACKEND_FLUTTER_HANDOFF.md, contracts/api/openapi.yaml,
its change log/examples, and your Flutter integration matrix first.

Reconcile contract versions, configure the staging API origin and managed
authentication, regenerate or update typed bindings, and connect the Express
adapter. Preserve one production write authority per domain and the approved UI.

Verify real staging journeys: guest browsing/cart → sign-in → purchase,
cart merge, price/stock conflicts, COD where configured, online payment
pending/failure/restart recovery, server-confirmed success, order history,
shipment events, and account/address/notification isolation.

Fix mobile integration failures and document backend issues in the handoff.
Record both contract hashes and tested app/API revisions. Update
FLUTTER_INTEGRATION_MATRIX.md and FLUTTER_NEXT_ACTION.md. Contribute
verified results to docs/build/FINAL_INTEGRATION_REPORT.md, preserving
the backend section. Report precisely what passed and what remains blocked.
```

A connection is complete when supported customer journeys pass against the actual staging services. Device profiling, native release checks, and the backend capacity report remain separate required evidence. Do not enable production checkout merely because the staging connection works.
