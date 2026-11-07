# JIMMY WAX UI inventory

## Visual direction extracted from the master UI pack

- Dark espresso canvas, faint warm/mahogany gradients, champagne-gold hairlines and CTAs.
- Editorial serif for brand statements; clean sans-serif for all operational UI.
- Rounded dark surfaces, clear image-first product cards, authentic leather-care photography.
- Bottom navigation: Home, Categories, Cart, Orders, Profile.
- Layout precedence: product image and price first; warm gold is reserved for action and status.
- Splash: one full-bleed, unaltered source product photograph with only the native JIMMY WAX wordmark over it; no boxed image, tagline or loading copy.
- Home hero carousel: four swipeable Flutter panels with distinct approved ImageGen campaign visuals; each carries its own exact editorial copy in the image. Three additional, distinct ImageGen promotion cards follow the benefits row. Pagination and CTAs remain native controls.
- Home category shortcuts use four individually generated transparent 3D icons with an engraved JIMMY WAX brass treatment, each within a clear outer champagne-gold ring; tap targets and labels remain native Flutter controls.
- Home/product benefit row uses four distinct authentic photo circles with the same gold ring; the empty wishlist uses separate approved shoe-and-heart art while copy, save/remove behavior and shopping actions remain native Flutter UI.
- Catalog includes native category selection, a price-range filter sheet, and Featured / price / name sorting; product photos and listing copy remain authentic/native rather than flattened screen art.
- Empty orders and empty cart use the owner's full-screen mascot scenes with native title, copy and actions; they render only when the cart/order data is really empty. See `docs/build/MASCOT_IMPLEMENTATION.md`.
- Mobile sign-in (new): owner-supplied mascot scenes as full-screen backdrops (no leather behind them) with native phone entry (+91, validation, grouped digits, consent links), six-digit OTP (autofill/paste, resend countdown, edit number, wrong/expired/rate-limit/offline states), and a non-blocking "You're in!" confirmation. Email sign-in remains as "Use email instead". Requires an SMS provider on the backend (see MASCOT_NEXT_ACTION.md).
- Order placed is a server-driven native confirmation (id, estimate, payment status, lines) with the cheering mascot; care guide steps can be ticked off with a mascot milestone card.
- App-wide leather backdrop (`SurfaceBackdrop`): every screen is transparent over the supplied leather surface photo with a warm tint; pages cross-fade.
- Order Details includes a product-free parcel/location illustration above the native tracking update notice and shipment timeline; product thumbnails remain authentic source-photo derivatives.
- Unknown routes use an approved brass-on-cognac generic-error illustration with native recovery copy and a Return to Home action.
- The Home guide teaser and Product Details both open a native four-step leather-care guide, using supplied product/applicator photography and Flutter-rendered instructions.
- Twinkle Shine Product Details adds a native swipeable image gallery with authentic bottle, sponge-application and cloth-application photos; thumbnails select images and a zoomable full-screen viewer preserves and returns the active selection.
- Product Details now gives every catalog item its own description, key benefits, suitable-surface guidance and box contents, followed by a native product-information card and clearly qualified delivery estimate. Twinkle Shine alone shows its supplied application photos and care steps.
- Product Details actions include favorite state, native share sheet with clipboard fallback, quantity-aware add-to-cart, and Buy now into an isolated checkout cart. Related products and curated care-kit pairings are native product cards; the pairing section explicitly notes that purchase-history recommendations are not connected.
- Customer reviews have native summary, rating distribution, empty/list states and a write-review form with required rating/title/body validation and optional photo attachment. Reviews/photos are session-local in this preview; no review service or persistent account identity is connected.
- Search no-results keeps native Flutter copy and a Clear search action; its one-shot illustration was rejected because the leather texture read as repeated embossing.
- Cart rows consolidate duplicate products and expose per-product quantity steppers; subtotal and checkout amount follow each change.
- Profile routes My Orders to order history, supports adding/editing/removing delivery addresses, and shares the selected generic payment-method preference with checkout (no payment credentials or third-party logos are stored).
- Help & Support provides native expandable in-app answers, a connection-troubleshooting page with the approved no-connection illustration, and a direct My Orders route; automatic network detection/store services are not connected. About JIMMY WAX uses authentic product photography with native brand copy.
- Notifications exposes order-status and offer/care-tip preferences; delivery still depends on connecting a store notification service.
- Terms and Privacy open explicit setup-required screens until the owner supplies official policy copy; Sign out explains that authentication is not connected and does not pretend to end a session.
- The cart coupon module opens a setup-required sheet; no sample offers, codes, eligibility rules or savings are presented until the store supplies its coupon rules.

## Source photography audit

| Source | Useful subject(s) | Runtime use |
|---|---|---|
| DSC06169.jpg | Brown shoes, bottle, cloth, brush, accessory flat lay | Brown-shoe kit / home promotion |
| Dsc06170.jpg | Brown shoes, kraft display, cloth | Collection atmosphere |
| DSC06202.jpg | Kit, bottle, shoe, brush | Product/kit supporting imagery |
| DSC06211.jpg | Complete kraft care kit | Featured kit |
| DSC06276.jpg | Silver pouch and bottle product variants | Polish & cloth variants |
| DSC06309.jpg | Black leather shoes and display pouches | Black-shoe care category |
| DSC06311.jpg | Full product family flat lay | Catalog/collection source |
| DSC06320.jpg | Display carton, brush, cloth | Accessories/category source |
| DSC06360.jpg | Bottle, brown shoe, rolled cloth | Primary polish product and hero |
| DSC06458.jpg | Product poured onto sponge | How-to-use step |
| DSC06504.jpg | Product poured onto cloth | How-to-use step |

## Native screen coverage

The Flutter app provides splash, home, category catalog, product detail, cart, address checkout, payment selection, order success, tracking, account, search, wishlist, the four-step leather-care guide and branded empty/error states. Product labels/prices are native text; no page is a raster screen.

## Product authenticity rules

1. Supplied photography is the only source for a shown JIMMY WAX/Twinkle Shine package.
2. Generated visual material must not invent or alter a bottle, pouch, or label. Reference-based campaign art may show a product only where the supplied packaging remains faithful to the authoritative source photo.
3. Product runtime art is derived from supplied photos and retains real bottle proportions, navy/gold label, pouches, cloth, brush, sponge, kraft packaging and shoes.

- Opening and startup: the app opens into a cinematic splash (camera push, wordmark resolve, gold line) while the store loads underneath; Home follows with no spinner screen. A one-time delivery-location pop-up (current location via Ola Maps, PIN, or area search) appears after Home settles; the Home header shows "Deliver to <area>" and reopens it. Guests browse freely and are asked for phone + OTP only at checkout. See `docs/build/LOCATION_AND_STARTUP.md`.
