# JIMMY WAX backend architecture — SUPERSEDED

This project no longer uses Supabase. The backend is its own service (PostgreSQL + Express API + read service +
workers + Next.js operator console) in `C:\Users\MSI\OneDrive\Desktop\jimmy&wax_backend`.
See that project's `docs/build/BACKEND_ARCHITECTURE.md`, `MIGRATION_PLAN.md` and `contracts/api/openapi.yaml`
(the canonical API contract; this app's earlier draft contract in `contracts/` is retired).

What the app uses:

* `lib/core/data/api_client.dart` — HTTP client: bearer tokens, single-flight refresh, secure refresh-token storage,
  error mapping, idempotency keys.
* `lib/core/data/api_store_repository.dart` — implements `StoreRepository` on top of the API.
* Server-owned rules: prices, stock, GST (18%, included in prices), ₹25 Cash-on-Delivery fee, shipping, totals,
  serviceable PIN codes, order idempotency. The app only displays what the server returns.
