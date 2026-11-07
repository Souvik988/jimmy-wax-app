# Flutter architecture (target and migration)

## Target
Feature-first layout under `lib/` (`app/`, `core/{theme,networking,storage,observability,errors,ui,money,domain}`, `features/<feature>/{presentation,application,data,domain}`), Riverpod for state/DI, `go_router` for navigation and deep links, Dio for HTTP, Drift for the bounded cache, platform secure storage for session material. Packages are added only when first used (no unused dependencies); versions are verified at that time and lockfiles committed.

Rules: widgets render state and dispatch actions; authoritative totals come from the server quote; one production write authority per domain (Supabase today, Express after parity - never dual-write); no empty layers.

## State of migration (2026-10-02)
| Piece | Status |
| --- | --- |
| `core/money/Money` (paise integers, Indian grouping, percentOff) | Done, used by all price/total UI and both adapters |
| `core/domain/cart.dart` (variant-ID lines, deterministic guest merge) | Done + tested; UI not yet migrated |
| `core/domain/checkout_state.dart` (state machine) | Done + tested; checkout UI not yet migrated |
| `core/errors/ApiFailure` (envelope mapping) | Done + tested |
| `app/config/AppConfig` (env, https rule, no preview in production) | Done + tested; `main()` uses it |
| Riverpod / go_router / Dio / Drift | Not added yet (F2 next) |
| `main.dart` extraction | Not started (5.2k lines) |

## Seams
`StoreRepository` remains the migration seam. Next: introduce feature repositories (`CatalogRepository`, `CartRepository`, `OrderRepository`, `PaymentRepository`) with a Supabase-backed implementation, an Express implementation behind `AppConfig.dataSource == expressApi`, and a contract-aligned fixture implementation used only when `ENABLE_PREVIEW_CATALOG` is set outside production.

## Build/Run
```
./tool/flutter.ps1 analyze --no-pub
./tool/flutter.ps1 test --no-pub
./tool/flutter.ps1 run --dart-define-from-file=.env.local.json
```
Config keys: `APP_ENV` (development|staging|production), `API_ORIGIN`, `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `ENABLE_PREVIEW_CATALOG`. Public values only.
