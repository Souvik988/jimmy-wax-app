# Owner inputs needed (Flutter)

Status key: PROVISIONAL = assumed so work could continue; CONFIRMED = owner said so.

## Consolidated questions
1. **Payment gateway** for UPI/cards (Razorpay, Cashfree, PayU, other)? Drives the Flutter SDK and `PaymentAttempt.provider`. *Until answered: COD-only path plus gateway-agnostic adapter.*
2. **Application identifiers**: Android `applicationId` and iOS bundle ID (currently `com.example.*`; cannot ship). PROVISIONAL proposal: `in.jimmywax.app` - change only if you own a different domain.
3. **Permission to download licensed/OFL fonts** (e.g. an editorial serif such as Playfair Display and a sans such as Inter) into `assets/fonts/`, or supply your licensed files. Not downloaded yet.
4. **Remove the forced 1.45 s splash delay** (keep the approved splash art only while data loads)? Spec asks for no artificial delay.
5. **Rename the project folder** to remove `&` (breaks `flutter test`); until then use `tool/flutter.ps1`.
6. **Initialise git** (none today; only a manual snapshot exists).
7. **Representative midrange Android device + network profile** for the performance budget.
8. Tax display (GST inclusive/exclusive), return/cancellation windows, COD limits, delivery SLAs.

## Business facts (all still PROVISIONAL / unconfirmed)
| Item | State |
| --- | --- |
| Prices and MRP | Seed values are UI reference values, not approved |
| Stock | 0 everywhere (intentional) |
| Shipping fee / free threshold / ETA | Unconfirmed |
| COD rules | Unconfirmed |
| Terms / Privacy text | Not approved; screens show setup-required |
| Support contacts | Not provided |

## Secure configuration required (never in the repo)
Supabase URL + publishable key per environment; `API_ORIGIN` per environment; gateway public key (from the server per attempt); FCM/APNs credentials (server side); Android upload keystore and passwords (CI secret store); Apple signing/provisioning (macOS CI).
