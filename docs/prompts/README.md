# JIMMY WAX — two complete implementation prompts

These prompts were prepared from the saved project, approved asset records, current Flutter code, and existing commerce database foundation on 2026-10-01. They are specific to JIMMY WAX / TWINKLE SHINE.

## Separate session start guides

- [Flutter session start guide](FLUTTER_START_GUIDE.md): its own setup, kickoff instruction, files to produce, and final connection instruction.
- [Express/Next.js session start guide](BACKEND_START_GUIDE.md): its own setup, kickoff instruction, files to produce, and final connection instruction.

Use these guides when developing in separate sessions. They share one API contract and exchange saved handoffs. Each session keeps its own resume checkpoint and integration matrix so progress cannot overwrite the other session's state. The guides add session coordination; the two master prompts remain the complete implementation requirements.

## Run them in this order

1. Open `01_FLUTTER_APPLICATION_MASTER_PROMPT.md` and copy the entire document into your development agent with this repository available. It audits and completes the Flutter customer app, establishes the API contract, and writes a backend handoff.
2. Open `02_EXPRESS_BACKEND_NEXTJS_ADMIN_MASTER_PROMPT.md` and copy the entire document into the backend agent in the same repository. It implements the shared contract, Express services/workers, and Next.js administration, then verifies the Flutter integration.
3. Return to the Flutter agent for any staging-integration corrections identified by the backend handoff. Keep both agents using the same canonical contract and progress files.

If your agent can read files directly, these are shorter kickoff instructions:

```text
Read docs/prompts/01_FLUTTER_APPLICATION_MASTER_PROMPT.md in full and execute it.
Use the existing repository and approved assets. Work through its phases,
preserve progress in files, and continue until the authorized implementation
and verification are complete. Ask only consequential missing business questions.
```

```text
Read docs/prompts/02_EXPRESS_BACKEND_NEXTJS_ADMIN_MASTER_PROMPT.md in full and
execute it. Read the Flutter handoff and canonical API contract first. Build
the Express backend and Next.js administration through all phases, verify
integration, and preserve precise checkpoints and unresolved external blockers.
```

One instruction starts the full phased work. Context limits are handled through saved checkpoints. Production provider configuration, merchant policies, signing, deployment authorization, and measured capacity still require real inputs and verification.

If you move to another tool or computer, supply the repository, `docs/`, approved assets, `master_ui_pack/`, and current database migrations. A prompt without these files cannot faithfully reuse the saved application or artwork. Share secrets only through secure environment/provider configuration.

## The two stacks

| Customer application | Backend and operations |
| --- | --- |
| Flutter/Dart | Node.js LTS + strict TypeScript + Express.js |
| Riverpod state/dependency management | Authoritative commerce API and separately scalable experience reads |
| go_router navigation/deep links | PostgreSQL + explicit transactional SQL/Drizzle |
| Dio networking | Managed authentication, retaining existing identity initially |
| Typed immutable models | Redis + BullMQ + durable database outbox/inbox |
| Bounded SQLite cache and secure session storage | Storage/CDN + payment/shipping/notification adapters |
| Real gateway SDK and server-confirmed payment state | Next.js App Router administration through Express APIs |
| Native accessibility, device profiling and signed releases | OpenTelemetry, CI/CD, infrastructure, recovery and load evidence |

The backend starts with a coherent commerce transaction boundary and independent workers. Experience/search/notification/media workloads can scale separately. Further microservice extraction requires measured need, clear data ownership, and tested consistency/failure behavior.

## The scale goal

The provisional profile means **one million registered customers**, with 100,000 daily active customers, 10,000 peak active sessions, about 500 sustained API requests/second, and a 2,000 requests/second burst test. It also includes large historical data, hot-product contention, outage tests, and CDN traffic measured separately. These are test assumptions; the project has not yet demonstrated this capacity.

One million simultaneous users is a different requirement and needs another workload/cost design. Smooth mobile rendering and backend scale are verified separately on named devices and infrastructure.

## What the project already has

Approved luxury visual direction, authentic product assets, working Flutter shopping screens, and a Supabase commerce foundation already exist. The prompts preserve them. They require fixes for monolithic app structure, precise money handling, typed cart/order models, full history, pagination, genuine payment/shipping integrations, and native release configuration.

Existing stock and checkout activation are deliberately disabled pending confirmed prices, physical inventory, shipping/COD rules, and policy. The Express migration explicitly preserves authorization and transfers checkout authority once, avoiding duplicated stock changes.

## Skills included where relevant

- `ui-ux-pro-max`, `frontend-design`, and optional `screenshot-to-code` for brand/UI/accessibility work.
- `supabase:supabase` and `supabase:supabase-postgres-best-practices` for retained services, migration, and database review.
- `vercel:nextjs`, React best-practice skills, and optional shadcn skills for administration.
- Optional `argent-screenshot-diff` and browser verification/audit skills for visual and web checks.
- Image-generation skills only for missing, authorized assets; approved assets remain the default.
- Hosting/environment/observability skills only for the platform actually selected.

Skills are development guidance, not runtime dependencies. The prompts describe fallback behavior when an optional skill is unavailable and require official Flutter documentation for native implementation.

## Shared handoff and definition of completion

Both prompts use `contracts/api/openapi.yaml` and contract examples/decisions. Separate sessions exchange `docs/build/FLUTTER_BACKEND_HANDOFF.md` and `docs/build/BACKEND_FLUTTER_HANDOFF.md`. Use `FLUTTER_NEXT_ACTION.md` and `BACKEND_NEXT_ACTION.md` for resume checkpoints, with role-specific progress/input/integration files as described in each guide. Combine final verified results in `docs/build/FINAL_INTEGRATION_REPORT.md`; any shared `NEXT_ACTION.md` should only link to the separate checkpoints.

Each phase must deliver working code and relevant evidence. Final reports distinguish verified implementation, externally unverified integrations, merchant-disabled capabilities, and optional work. Production readiness requires actual authorization/payment/inventory/migration/recovery/load checks, not only successful compilation.

The implementation guidance was checked against official [Flutter architecture](https://docs.flutter.dev/app-architecture/recommendations), [Flutter performance](https://docs.flutter.dev/perf/best-practices), [Express production guidance](https://expressjs.com/en/advanced/best-practice-performance/), and [Next.js BFF documentation](https://nextjs.org/docs/app/guides/backend-for-frontend). The performance and workload numbers above are proposed project acceptance targets.
