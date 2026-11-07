# Splash and motion assets — 6 October 2026

This map supersedes the splash, category-header and Home/discovery imagery choices in [the earlier discovery map](DISCOVERY_ASSET_MAP_2026-10-06.md). The earlier imports remain preserved; they no longer define these components' appearance.

## Portrait splash

The visual reference is the first phone panel in `master_ui_pack/master_ui_pack.png` (1536 × 1024 montage): polished brown shoes on the left, a Twinkle Shine bottle on the right, amber studio light and dark upper space for branding. The isolated interior reference is approximately 260 × 525 pixels, with baked typography and a page indicator. No separate full-resolution original portrait photograph was found in the inspected pack or repository. `jimmy-wax-splash-final.png` is a Home-screen capture, not the splash artwork.

The new portrait is an **ImageGen reconstruction of that composition**, not the exact original image or an unaltered product photograph. It removes baked UI text and the page indicator so the app can draw branding and motion natively. Generated packaging detail must not be used as authoritative catalog imagery or business data.

| Role | Path | Dimensions |
| --- | --- | --- |
| Visual direction reference | `master_ui_pack/master_ui_pack.png` | 1536 × 1024 montage |
| Inspection-only panel crop | `docs/qa/master-splash-reference-crop.png` | 260 × 525 |
| Preserved ImageGen output | `assets/master/backgrounds/jimmy_wax_splash_portrait_v02.png` | 853 × 1844 |
| Optimized runtime portrait | `assets/runtime/backgrounds/jimmy_wax_splash_portrait_v02.webp` | 853 × 1844; 208,068 bytes |

`lib/features/startup/splash_screen.dart` uses this portrait as the opening background. On portrait screens it fills the viewport with `BoxFit.cover` and a right-aligned focal point to retain the bottle. On landscape screens it uses `BoxFit.contain` in the right portion of the screen, with branding on the left. The former wide photo strip and blurred duplicate background are superseded.

The `JIMMY WAX` wordmark, `TWINKLE SHINE`, `PREMIUM LEATHER POLISH`, and the gold line are native Flutter elements. The scene and wordmark reveal once; the gold line draws during the 2.6-second opening. The opening clock starts after the first decoded artwork frame has painted, and its completion callback controls the transition into the store. Asset loading cannot consume the visible animation time. Branding sits in safe upper space. Reduced-motion settings show the final state as soon as the artwork is ready and impose no extra wait. Runtime imagery contains no clickable UI or baked loading state.

## Restored mascot category header

| Role | Preserved master | Runtime asset | Dimensions |
| --- | --- | --- | --- |
| Original Browse by Category mascot artwork | `assets/master/category_experience/category_hero_browse_v01.png` | `assets/runtime/category_experience/category_hero_browse_v01.webp` | 1122 × 1402 |

`CategoryHero` uses the artwork's original 1122 / 1402 aspect ratio and `BoxFit.contain`, keeping the mascot's face, body and product arrangement visible. The category artwork's existing brand/heading remain intact. Search is native, with a 16-dp overlap at the bottom of the artwork. The hero uses the existing one-time `ScrollReveal`; navigation, search, category state, typography tokens and dynamic catalog counts remain part of the existing architecture.

## Square Home shortcuts and native discovery cards

Home's Polish, Care Kits, Accessories and Gift Pack shortcuts now use rectangular photo regions from the approved original category artwork. Each shortcut has a 72 × 72 rounded-square native viewport. Discovery cards use the same photo family, with native titles, calculated product counts and arrows below the images. `ArtworkPhoto` performs clipping in Flutter; source pixels are preserved.

The Why Jimmy Wax benefit row also uses rounded-square 56 × 56 photo frames, retaining its existing authentic product/application images and labels. Testimonial portrait avatars and native checkout step indicators retain their existing shapes.

All source images below are 1122 × 1402. Coordinates are in source-image pixels and exclude the poster's perimeter frame, baked title, product count and arrow.

| Category / Home shortcut | Runtime source under `assets/runtime/category_experience/` | `Rect.fromLTWH(x, y, width, height)` | Home use |
| --- | --- | --- | --- |
| Leather Polish / Polish | `category_leather_polish_v01.webp` | `60, 160, 1002, 835` | Yes |
| Cleaning Kit / Care Kits | `category_cleaning_kit_v01.webp` | `60, 165, 1002, 815` | Yes |
| Brush & Tools / Accessories | `category_brush_tools_v01.webp` | `60, 160, 1002, 820` | Yes |
| Sponges | `category_sponges_v01.webp` | `60, 165, 1002, 820` | No |
| Gift Packs / Gift Pack | `category_gift_packs_v01.webp` | `60, 165, 1002, 870` | Yes |
| Travel Care | `category_travel_care_v01.webp` | `60, 160, 1002, 810` | No |

The shared `ArtworkPhoto` component is `lib/core/ui/artwork_photo.dart`. Current mappings are in `CategoryDefinitions` in `lib/features/catalog/category_experience.dart` and the Home shortcut configuration in `lib/main.dart`. Native card clipping, consistent image proportions, press feedback and selected-state transitions provide the interaction; the artwork is decorative and does not replace interactive elements.

The supplied v02 circular compositions are preserved at `assets/master/discovery/category_*_photo_v02.png`, with their existing 640 × 640 runtime WebP derivatives in `assets/runtime/categories/`. Their gold rings are baked into the image pixels. These files are no longer referenced by the Home shortcuts or category discovery components documented here. The supplied `discovery_row_reference_v02.png` remains a reference only. Source Downloads files are untouched.

## Product-image and data boundaries

Sellable product cards retain their existing catalog image mapping and authentic photography under `assets/runtime/products/`. No generated splash or category composition replaces a product's actual catalog identity. Prices, stock, product counts, cart quantities and availability continue to come from the application's data/state models. These asset changes do not create a second cart or wishlist implementation.

Native screenshot review, build identification and final functional results are recorded separately in the QA documentation. This map records provenance and integration choices, not an assertion that the generated portrait is the exact original photographic file.
