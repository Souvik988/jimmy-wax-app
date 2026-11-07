# Local backend development (JIMMY WAX API — no Supabase)

The app talks to the JIMMY WAX REST API. The backend lives in the sibling project
`C:\Users\MSI\OneDrive\Desktop\jimmy&wax_backend` (PostgreSQL + Express + Next.js operator console).
The old `supabase/` folder in this project is **kept for history only** — nothing uses it any more.

## 1. Start the backend (Docker Desktop must be running)

```powershell
cd "C:\Users\MSI\OneDrive\Desktop\jimmy&wax_backend\backend"
pnpm install                      # first time only
powershell -ExecutionPolicy Bypass -File scripts/dev-stack.ps1 -Reset
```

This starts PostgreSQL, the API (:4000), the read service (:4001) and a gateway on **http://localhost:8080**
(Android emulator: **http://10.0.2.2:8080**). `-Reset` rebuilds the database from the migrations + catalogue seed
(your four products, prices as in the app, ₹40 shipping, free over ₹2,000, GST 18% included, ₹25 COD fee).

Local store switches (development only): stock is 0 and checkout is OFF after a reset, exactly like production.
To try ordering locally, open the operator console or run in the backend folder:

```powershell
docker exec jimmywax-backend-postgres-1 psql -U postgres -d jimmywax_dev -c "update inventory_positions set on_hand = 25" -c "update store_settings set checkout_enabled=true, checkout_policy_confirmed=true"
```

## 2. Run the app

`.env.local.json` (already created, contains no secrets):

```json
{ "APP_ENV": "development", "API_ORIGIN": "http://10.0.2.2:8080", "OLA_MAPS_API_KEY": "<your Ola Maps key>" }
```

`OLA_MAPS_API_KEY` powers the delivery-location pop-up (see `docs/build/LOCATION_AND_STARTUP.md`). The file is git-ignored; leave the key out and the location feature simply switches itself off.

```powershell
./tool/flutter.ps1 run --dart-define-from-file=.env.local.json
```

* Real phone: use your PC's LAN address instead of `10.0.2.2` (e.g. `http://192.168.1.20:8080`).
* Release builds require an **https** `API_ORIGIN`.

## 3. Sign-in for testing

* **Demo phone:** `9800000001`, code **`123456`** (works without any SMS provider; the account is flagged "demo" in the console).
* Email + password also works (password at least 10 characters).
* Other phone numbers need an SMS provider (not configured) — the app then tells the customer to use email.
* Delivery area: PIN **743287** only for now (more can be added in the console → Shipping areas).

## 4. Checks

```powershell
./tool/flutter.ps1 analyze --no-pub
./tool/flutter.ps1 test --no-pub                                   # unit + widget tests (mocked HTTP)
./tool/flutter.ps1 test --no-pub test/live --dart-define=LIVE_API_ORIGIN=http://127.0.0.1:8080   # real backend must be running
```
