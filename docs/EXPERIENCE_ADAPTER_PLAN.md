# Experience Studio adapter

The Flutter app reads the public published Experience Studio bundle and retains
the hand-tuned storefront as its complete fallback.

## Implemented

- `ExperienceRepository` sends the app capability header, honours ETags, uses
  conditional refresh, never caches a draft-preview token, and restores the
  last valid published bundle for offline cold starts.
- `JimmyWaxApp` restores cached experience and catalogue data without delaying
  the splash, refreshes the experience and store policy every 60 seconds/on
  resume, and applies `enabled:false` as the built-in fallback.
- All thirteen app block types render through reusable Experience widgets:
  hero carousel, category shortcuts, product rail, benefits, testimonials,
  care ritual, announcement bar, promo cards, banner, rich text, FAQ, trust
  strip and spacer. Unknown or inapplicable blocks are inert.
- Published media is limited to app assets and safe HTTPS image URLs, with
  focal alignment, semantic alt text and caching. Actions route only through a
  typed allow-list for products, categories, collections, native screens and
  HTTPS/external support actions.
- Home follows the published block order. Category, product and cart pages
  render their page blocks alongside native commerce content and honour
  product `nativeSections` visibility. The contract does not yet state block
  placement around native content; the safe default is before-native and the
  precise backend request is recorded as `DASH-BR-051`.
- Chrome, navigation, token overrides, store pause/closed checkout state,
  version policy, debug draft-release marker, profile/help configuration,
  custom-scheme deep links and production config guards are all connected.

## Fallback guarantee

Missing, malformed, offline, disabled, unrecognised or incompatible Experience
content never blanks the storefront. The app shows the existing hand-tuned
screen and retains the last verified public bundle when available.

## Local verification

Use the plain-path junction because the workspace name contains `&`:

```powershell
New-Item -ItemType Junction -Path C:\jwapp2 -Target 'C:\Users\MSI\OneDrive\Desktop\jimmy&wax_app'
cd C:\jwapp2
flutter analyze
flutter test
```

For a dashboard draft, use its short-lived debug command containing
`EXPERIENCE_PREVIEW_TOKEN`; preview tokens and preview catalogues are refused
by release/production configurations. Never add a real token to this document,
source, test fixture or committed environment file.
