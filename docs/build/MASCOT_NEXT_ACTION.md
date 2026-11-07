# Mascot: next actions

## External blockers (cannot be done in the app)

1. **SMS provider for Supabase phone auth.** Mobile OTP sign-in cannot work until the project has phone auth enabled with a provider (Twilio, MessageBird, Vonage, or a custom SMS hook). In India, DLT sender-id and template registration is required before production SMS is delivered. Until then the backend answers "phone provider disabled" and the app shows "Mobile sign-in isn't available right now. Please use email instead."
2. **Merchant/legal inputs:** official Terms of Service and Privacy Policy copy (the consent links currently open the setup-required screens), and the consent wording the merchant wants next to "Continue".
3. **Rate-limit policy:** confirm SMS send/verify limits in Supabase Auth settings (`sms_sent`, `otp_length = 6`, resend interval) so the 30 s UI cooldown matches the server.

## Verify against a real project (once #1 is done)

1. In `supabase/config.toml` enable `[auth.sms]` with a provider (or `[auth.sms.test_otp]` for local development) and `otp_length = 6`.
2. Run the app with `--dart-define-from-file=.env.local.json` and exercise: send code, wrong code, expired code, 6+ sends (rate limit), airplane-mode send/verify, resend after cooldown.
3. Confirm that `AuthException.code` values map as expected in `SupabaseStoreRepository._mapOtpError` (`over_sms_send_rate_limit`, `otp_expired`, `phone_provider_disabled`, `sms_send_failed`); adjust the mapping to what the live API returns.
4. Confirm a first-time phone user gets a `profiles` row (trigger on `auth.users`) and that `loadUserData` works for users without an email.
5. Add an integration test against the local Supabase stack for the full sign-in → merged guest cart path.

## Product follow-ups

1. Order history list (the data layer returns only the latest order; empty-orders is correct for that query, but a list endpoint is needed for real history).
2. Replay the action that triggered sign-in (wishlist save, review) after the flow returns.
3. Persist care-guide progress per account and extend the encouragement milestones (first saved item, first review) once those events exist.
4. Full-body or additional mascot poses (resend/timer, error, offline) if the owner commissions them; the current runtime set is the six mascot-only crops.
5. Optional: higher-resolution mascot masters (current crops are ≤560 px wide from 941 px concepts); re-export at 2× if the owner can supply larger source art.
6. Add more countries only with delivery coverage; the selector already supports it (`supportedCountries`).
7. Autofill: Android SMS Retriever / User Consent API can be added later (platform channel or `sms_autofill`) to fill the code without the keyboard suggestion; the field already declares `oneTimeCode`.
