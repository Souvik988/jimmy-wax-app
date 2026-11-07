# Contract change log

## 0.1.0-draft - 2026-10-02
- Initial provisional contract proposed by the Flutter session (36 paths, 37 schemas, OpenAPI 3.0.3).
- Lint: `npx @redocly/cli lint contracts/api/openapi.yaml` is valid (12 warnings; rule levels in `redocly.yaml`).
- Examples cover: success, empty page, validation failure, expired session, stale quote, stock conflict, rate limit, idempotency conflict, pending payment, cart merge conflicts, shipped order, notification preferences.
- Fixture-only behaviour: none yet. The existing `PreviewStoreRepository` is not contract-aligned.
- SHA-256 of `openapi.yaml` is recorded in `docs/build/FLUTTER_BACKEND_HANDOFF.md`.
