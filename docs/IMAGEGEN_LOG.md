# ImageGen production log

## 2026-10-01 — I3D-01 through I3D-04 premium category icon family

- Built-in ImageGen, one transparent 3D icon output per category; approved after individual visual inspection.
- Exact engraved brand treatment: `JIMMY WAX` appears on the brass medallion, plaque, inlay or tag respectively; the gold outer circle is intentionally rendered natively by Flutter to remain crisp at every density.
- Masters: `assets/master/icons/jimmy_wax_icon_polish_tin_v01.png`, `jimmy_wax_icon_care_kit_v01.png`, `jimmy_wax_icon_accessories_brush_v01.png`, and `jimmy_wax_icon_gift_pack_v01.png`.
- Optimized transparent 512×512 runtime PNGs saved under `assets/runtime/icons/`; integrated into the four home category shortcuts and verified in the compiled preview.

## 2026-10-01 — BAN-07 Easy Application

- Source truth: `assets/DSC06458.jpg`.
- Built-in ImageGen, reference-based promotion generation.
- Approved exact in-image copy: `JIMMY WAX / EASY APPLICATION / CARE MADE SIMPLE / POLISH. BUFF. STEP OUT.`
- Master: `assets/master/banners/jimmy_wax_promo_easy_application_v01.png`.
- Runtime: `assets/runtime/banners/jimmy_wax_promo_easy_application_v01.jpg`.
- Integrated as the third home promotion card; screen QA pending fresh preview build.

## 2026-10-01 — BAN-06 Gift Better Shoe Care

- Source truth: `assets/DSC06276.jpg`.
- Built-in ImageGen, reference-based promotion generation.
- Approved exact in-image copy: `JIMMY WAX / GIFT BETTER / SHOE CARE / A THOUGHTFUL RITUAL FOR EVERY PAIR`.
- Master: `assets/master/banners/jimmy_wax_promo_gift_better_shoe_care_v01.png`.
- Runtime: `assets/runtime/banners/jimmy_wax_promo_gift_better_shoe_care_v01.jpg`.
- Integrated as the second home promotion card; screen QA pending fresh preview build.

## 2026-10-01 — BAN-05 Leather Care Essentials

- Source truth: `assets/DSC06320.jpg`.
- Built-in ImageGen, reference-based promotion generation.
- Approved exact in-image copy: `JIMMY WAX / LEATHER CARE / ESSENTIALS / DETAILS MAKE THE DIFFERENCE`.
- Master: `assets/master/banners/jimmy_wax_promo_leather_care_essentials_v01.png`.
- Runtime: `assets/runtime/banners/jimmy_wax_promo_leather_care_essentials_v01.jpg`.
- Integrated into the home promotion card; screen QA pending fresh preview build.

## 2026-10-01 — BAN-04 Premium Care for Every Step

- Source truth: `assets/DSC06169.jpg`.
- Built-in ImageGen, reference-based campaign generation.
- Approved exact in-image copy: `JIMMY WAX / PREMIUM CARE / FOR EVERY STEP / THE COMPLETE SHOE CARE RITUAL`.
- Master: `assets/master/banners/jimmy_wax_home_hero_premium_care_every_step_v01.png`.
- Runtime: `assets/runtime/banners/jimmy_wax_home_hero_premium_care_every_step_v01.jpg`.
- Integrated into carousel slide 4; screen QA pending fresh preview build.

## 2026-10-01 — FND-01 brand surface — APPROVED

- Purpose: product-free vertical studio material for native Flutter splash and content surfaces.
- Prompt: “Create a seamless-looking premium mahogany and espresso leather-care studio surface with no products or objects… fine dark mahogany grain, realistic leather microtexture, soft falloff… no packaging, bottles, shoes, brushes, people, logos, typography or watermark.”
- References: Master UI pack palette and supplied photography material language; no product image submitted because preserving label fidelity is required.
- Inspection: accepted. A warm leather wall and mahogany tabletop are materially credible, free of invented product geometry/text, and provide uncluttered native-text negative space.
- Approved master: `assets/master/backgrounds/jimmy_wax_brand_surface_v01.png`.
- Optimized runtime: `assets/runtime/backgrounds/jimmy_wax_brand_surface_v01.jpg` (720x960, JPEG quality 88).

## 2026-10-01 — FND-02 order-success bokeh background — APPROVED

- Purpose: order-success screen background with open central space for native order status and actions.
- Prompt: “Create a quiet, premium dark espresso background with a very restrained number of tiny soft champagne-gold bokeh specks in the upper corners and outer edges. Keep the central 70 percent clean and dark for native Flutter success text and controls.” No products, logos, lettering, checkmark, confetti or watermark.
- References: Master UI pack order-success panel (dark background, gold success mark); no product reference needed.
- Inspection: accepted. The generated frame has a deep espresso center, modest golden bokeh near the perimeter, no invented objects, and a legible text-safe area.
- Approved master: `assets/master/backgrounds/jimmy_wax_order_success_bokeh_v01.png` (1086x1448).
- Optimized runtime: `assets/runtime/backgrounds/jimmy_wax_order_success_bokeh_v01.jpg` (720x960, JPEG quality 88).
- Integration: `OrderSuccessScreen` background in `lib/main.dart`.

## 2026-10-01 — FND-CAND-01 / FND-CAND-02 transparent particle overlay — REJECTED

- Purpose: reusable sparse celebratory decoration.
- References: palette only; product-free decorative layer.
- Attempt 1 prompt requested sparse transparent antique-champagne bokeh at the outer border. Inspection found red/yellow alpha fringe and a glitter-heavy appearance.
- Attempt 2 prompt reduced the count and specified clean alpha edges. Inspection still found red edge halos and large bokeh circles that looked opaque on transparency.
- Decision: both candidates rejected and left outside the repository. No production component references them. A screen-specific opaque bokeh background (FND-02) was generated instead and passed inspection.

## 2026-10-01 — PRD-12 Twinkle Shine bottle cutout — two attempts REJECTED

- Reference: supplied original `assets/DSC06360.jpg`; second attempt used a tight crop of the same original source to aid fidelity.
- Purpose: transparent bottle cutout for the Flutter product library.
- Attempt 1: strict background-extraction prompt requested unchanged bottle pixels, cap geometry and label. Inspection showed regenerated label detail and geometry drift.
- Attempt 2: close-cropped reference and explicit pixel-preservation instructions improved isolation, but the label/marks were still redrawn and a fringe remained around the cutout edges.
- Decision: reject both outputs. Neither was copied into the repository or used in the app. Production continues to use the authentic supplied photographs and their semantic runtime derivatives; no synthetic bottle is accepted.

## 2026-10-01 — FND-03 subtle leather texture — four attempts REJECTED

- Purpose: quiet, reusable dark calfskin texture behind native UI surfaces.
- References: the Master UI Pack's espresso/leather palette and the supplied JIMMY WAX product world; no product reference was needed because the asset is material-only.
- Prompt direction: square, near-black espresso calfskin with very fine natural pores, low contrast, even soft lighting, no seams, embossing, objects, lettering or logos.
- Inspection: all four generations introduced visibly repeated directional grain. Attempt 1 was a coarse basket-weave; attempts 2–4 reduced the contrast but retained a conspicuous diagonal or embossed pattern. The last pass was closest in color but still did not read as the subtle natural material required by the UI pack.
- Decision: reject all four. None was copied into the repository, registered, or integrated. FND-01 remains the accepted product-free brand surface; do not substitute these patterned candidates as texture tiles.

## 2026-10-01 — ST-01 empty-cart illustration — APPROVED

- Purpose: replace the generic shopping-bag symbol in the empty-cart state.
- References: Master UI Pack's espresso/champagne palette and warm luxury treatment. No JIMMY WAX product or packaging is depicted.
- First prompt requested a transparent espresso leather tote and a small gold sparkle. Inspection found a red/orange alpha halo around the sparkle and silhouette. A reference-based sparkle-removal edit and an edge-cleanup edit were both inspected and rejected because red fringe remained.
- Final prompt switched to an opaque, flat near-black espresso ground (#0B0806), an empty open leather tote, restrained gold hardware, and no glow/sparkle/text. Inspection: tote silhouette is clean, restrained, readable at small mobile size, and the dark field sits within the app canvas palette. No product, invented label, lettering or watermark appears.
- Approved master: `assets/master/states/jimmy_wax_empty_cart_v01.png` (1448x1086).
- Optimized runtime: `assets/runtime/states/jimmy_wax_empty_cart_v01.webp` (960x720, 31 KB).
- Integration: `CartScreen` empty state through the reusable `EmptyState` image option; native empty-state title/body remain Flutter text.

## 2026-10-01 — PRD-13 front-facing pouch cutout — REJECTED (one-shot)

- Purpose: isolated silver Twinkle Shine pouch for the product gallery.
- Reference: `assets/DSC06276.jpg`, the original JIMMY WAX pouch photograph; reference-based background extraction requested.
- Prompt: “Isolate only the single front-facing silver foil Twinkle Shine pouch in the center foreground, including its original white cap; exclude the brown shoe, kraft card, display carton, other pouches, and tabletop. Preserve the pouch's exact outline, proportions, foil wrinkles, seal edges, cap shape, front navy-and-gold label, JIMMY WAX/TWINKLE SHINE lettering, character art, symbols, colors, and all visible printing exactly as photographed. Do not redraw, reinterpret, correct, invent, or retype any part of the label. Remove only the surrounding scene to true transparency.”
- Inspection against the original: the generated label/cartoon/small print and foil highlights were visibly repainted, and a pale fringe remained around the pouch silhouette. Product identity did not meet the source-faithfulness bar.
- Decision: reject this single generation; no re-prompt or edit was made. It was not copied into production. Existing authentic pouch photography remains the gallery fallback at `assets/runtime/products/twinkle_shine_pouch_duo_v01.jpg`.

## 2026-10-01 — PRD-14 rolled microfiber cloth cutout — REJECTED (one-shot)

- Purpose: isolated authentic cloth cutout for the product gallery.
- Reference: `assets/DSC06169.jpg`, the supplied full-kit photograph showing the rolled gray microfiber cloth with navy-and-gold ribbon.
- Prompt requested isolation of only the rolled cloth, preservation of its exact pile/shape and the existing JIMMY WAX ribbon mark, with transparent background and no added shadow/glow.
- Inspection against the source: the cloth silhouette and texture were approximated rather than preserved, the small ribbon emblem was reinterpreted, and colored fringe remained around the edge.
- Decision: reject this single generation; no re-prompt or edit was made. It was not copied into production. Use the authentic complete-kit photograph at `assets/runtime/products/jimmy_wax_complete_care_kit_v01.jpg` as the fallback.

## 2026-10-01 — ST-06 generic error illustration — APPROVED (one-shot)

- Purpose: branded generic-error art for Flutter's unknown-route fallback; all copy and navigation remain native Flutter UI.
- Reference: `assets/master/states/jimmy_wax_no_connection_v01.png` for dark espresso, brushed champagne metal and lighting only; compared against the supplied Master UI Pack. The wireless symbol and all product packaging were excluded.
- Prompt: “Use case: stylized-concept. Asset type: 4:3 premium Flutter generic-error state illustration for the JIMMY WAX leather-care app. Input images: Image 1 is a style reference only for the dark espresso background, understated leather surface, champagne-metal lighting and premium material finish. Do not reproduce its wireless symbol. Scene/backdrop: uncluttered near-black espresso studio ground with a softly lit, natural fine-grain leather surface. Subject: a single sculptural champagne-gold exclamation mark, formed as a clean vertical brass bar with a separate round brass dot aligned below it, subtly mounted on a small dark-cognac leather medallion; a narrow gap in the medallion edge suggests a temporary interruption, not damage. Style/medium: restrained 3D editorial still life, premium fashion-house finish, crisp coherent geometry and soft realistic contact shadow. Composition/framing: centered object with generous dark negative space; 4:3 landscape crop, readable when displayed modestly sized inside a mobile error page. Lighting/mood: warm soft key light, controlled narrow gold highlights, calm and reassuring rather than alarming. Color palette: espresso, dark mahogany, cognac and champagne gold. Materials/textures: brushed brass and subtle natural leather grain; no repeating embossing, crosshatch or reptile pattern. Constraints: this is illustration only; title, explanation and return action will be native Flutter UI. No product packaging or brand marks. Avoid: Wi-Fi/signal shapes, red warning colors, cracks, flames, distressed/damaged leather, extra props, duplicated exclamation marks, text, logos, app interface, borders, phone frame, watermark, glitter, busy texture.”
- Inspection against the Master UI Pack and approved ST-05 art: the brass alert mark is intact and readable, materials stay in the espresso/cognac/champagne family, the medallion rim's small gap reads as an interruption without suggesting damage, and no text, product, logo or watermark appears. The optimized 960×720 WebP was inspected for edge and detail retention.
- Decision: approved and integrated into `GenericErrorScreen`, used as `MaterialApp.onUnknownRoute` fallback. A widget test verifies both fallback display and return-to-home behavior.

## 2026-10-01 — ST-05 no-connection illustration — APPROVED (one-shot)

- Purpose: branded connection-help artwork; page title, explanation and navigation remain native Flutter UI.
- Reference: approved empty-cart artwork at `assets/master/states/jimmy_wax_empty_cart_v01.png` for palette/material/lighting only, plus the supplied Master UI Pack for the overall dark espresso and champagne-gold visual direction. The tote and product packaging were explicitly excluded.
- Prompt: “Use case: stylized-concept. Asset type: 4:3 premium Flutter empty-state illustration for the JIMMY WAX leather-care app, for a no-internet/offline state. Input images: Image 1 is a style reference only for the approved dark espresso, warm leather, controlled champagne-gold lighting and refined material finish. Do not reproduce its tote or any bag. Scene/backdrop: deep espresso near-black studio background, softly graduated and uncluttered. Subject: one clear sculptural champagne-gold Wi-Fi signal mark with a small intentional break in the upper signal arc to communicate a lost connection; include a simple round base dot. No phone, router, cable, person, shoe, product or packaging. Style/medium: premium restrained 3D editorial illustration, tactile metal, realistic soft shadows, clean silhouette, luxurious but understated; match the tonal restraint of Image 1 without copying its subject. Composition/framing: centered single object, generous dark negative space around it, landscape 4:3 framing, readable when displayed as a small mobile empty-state image. Lighting/mood: soft warm key light and narrow gold edge highlights, calm, not dramatic. Color palette: espresso, dark mahogany, champagne gold only. Materials/textures: smooth brushed brass signal mark, subtle natural leather-like grounding surface if needed; no repeating embossing, crosshatch, reptile grain or glitter. Constraints: artwork only; all title, explanation and retry controls will be native Flutter UI. No product or brand marks. Avoid: text, letters, numbers, app interface, borders, phone frame, watermark, extra props, duplicated arcs, malformed wireless symbol, bright red/blue, busy texture.”
- Inspection against the supplied Master UI Pack and approved empty-cart art: intact recognizable Wi-Fi arcs with one deliberate upper-arc gap, smooth warm-dark ground, controlled gold highlights, no text, watermark, product or packaging. Accepted after visual inspection; the 960×720 WebP runtime derivative was re-inspected and retains clean edges and legibility.
- Decision: approved and integrated in the Help & Support → Connection help route. App-level connectivity detection and store ordering services are not connected, so the page gives troubleshooting guidance without claiming to detect or restore a live connection.

## 2026-10-01 — ST-02 empty-wishlist illustration — APPROVED (one-shot)

- Purpose: dedicated visual for the empty wishlist, distinct from the empty-cart tote.
- Prompt: one opaque 4:3 premium fashion-house still life: a crisp champagne-gold heart above a polished cognac dress shoe on a dark mahogany plinth; espresso/near-black studio, warm restrained rim light and sparse gold dust. No text, logo, watermark, UI, care-product package or people.
- References: compared against the supplied JIMMY WAX photo set and master UI pack. No package or brand mark appears, so there is no generated alteration of the source product; the shoe/heart subject is supporting state artwork, not a product photograph.
- Inspection: the first production candidate is a clean, well-formed shoe-and-heart composition with dark warm tones, crisp edges and no visible lettering or watermark. It complements the existing dark/gold state-art direction while remaining visually distinct from ST-01.
- Approved master: `assets/master/states/jimmy_wax_empty_wishlist_v01.png` (1448x1086).
- Optimized runtime: `assets/runtime/states/jimmy_wax_empty_wishlist_v01.webp` (960x720, 45 KB).
- Integration: native wishlist route launched from Profile; saved items support add-to-cart and remove, and the empty state has a native Explore care action.
- Execution note: an inspection-recovery call inadvertently invoked ImageGen a second time and produced a flattened generic white UI mockup with baked-in text. It was rejected and left outside the repository; no further generation/edit was made for ST-02.

## 2026-10-01 — ST-03 no-orders illustration — APPROVED (one-shot)

- Purpose: dedicated visual for the empty order-history state, visually distinct from the tote and shoe/heart artwork.
- Prompt: one opaque 4:3 still life: an unprinted ivory order slip with three embossed horizontal rules in a stitched dark-espresso leather holder on mahogany; restrained gold ribbon detail and warm rim light. No text, letters, numbers, logo, product package, shoe, person, watermark or UI.
- References: compared with the master UI pack's espresso/mahogany/champagne treatment and supplied product photos; no product or brand mark is depicted, so no packaging pixels are regenerated.
- Inspection: accepted. The centered receipt-holder silhouette reads clearly at small size; the slip has only three abstract rules and no text; materials and lighting align with the dark luxury palette.
- Approved master: `assets/master/states/jimmy_wax_no_orders_v01.png` (1448x1086).
- Optimized runtime: `assets/runtime/states/jimmy_wax_no_orders_v01.webp` (960x720, 38 KB).
- Integration: `OrdersScreen` uses the image in its empty state with native copy and Browse care action to Categories.

## 2026-10-01 — ST-04 search no-results illustration — REJECTED (one-shot)

- Purpose: dedicated no-match artwork for product search.
- Prompt: opaque 4:3 premium still life of an antique-champagne magnifying glass resting diagonally on dark espresso leather, its lens showing only empty grain and a restrained reflection. No text, symbols, UI, products, logos or watermark.
- References: compared with the supplied photos and master UI pack. No JIMMY WAX package or product was included.
- Inspection: the magnifier was crisp and text-free, but its zoomed leather surface read as a high-contrast repeating embossed/reptile-like pattern, conflicting with the approved smooth restrained brand textures.
- Decision: reject this one-shot candidate; it was not copied or integrated, and no re-generation/edit was made. Search results retain a native search-off symbol, with a new Flutter Clear search action.

## 2026-10-01 — PRD-16 yellow applicator-sponge cutout — REJECTED (one-shot)

- Purpose: isolated yellow applicator for the JIMMY WAX accessory gallery.
- Reference: `assets/DSC06458.jpg`, the supplied sponge-application photograph showing the actual yellow rectangular applicator.
- Prompt requested only that sponge, preserving its photographed warm-yellow color, porous surface, softened corners and thin rectangular proportions, with transparent background.
- Inspection against the source: the generated applicator became substantially thicker and more oblique than the photographed pad, and a yellow fringe remained around the cutout edge.
- Decision: reject this single generation; no re-prompt or edit was made. It was not copied into production. Use the authentic application photo at `assets/runtime/education/twinkle_shine_apply_to_sponge_v01.jpg` as the fallback.

## 2026-10-01 — BEN-01 Premium Shine icon — REJECTED (one-shot)

- Purpose: first icon in the home/product benefit row.
- References: Master UI Pack's restrained gold-on-espresso benefit treatment; no product or packaging was depicted.
- Prompt requested one isolated 3D cognac leather swatch with a controlled gold highlight and tiny glint, transparent background, no bloom or logos.
- Inspection: the glint retained colored edge fringe and the photoreal swatch treatment did not match the established photo-circle family used for category shortcuts.
- Decision: reject this single generation; no re-prompt or edit was made. It was not copied into production. The benefit row uses four distinct authentic polish, shoe-care, sponge-application and cloth-application photographs instead.

## 2026-10-01 — PRD-15 wooden shoe-brush cutout — REJECTED (one-shot)

- Purpose: isolated brush cutout for the JIMMY WAX accessories gallery.
- Reference: `assets/DSC06169.jpg`, the supplied full-kit photograph showing the complete wooden brush at lower-right.
- Prompt requested only the real brush, preserving its exact rounded wooden block, stained grain, bristle direction/density and diagonal orientation, with transparent background.
- Inspection against the source: generated bristles became oversized tuft-like clusters, the brush proportions changed, and a red halo remained around the transparent silhouette.
- Decision: reject this single generation; no re-prompt or edit was made. It was not copied into production. Use the authentic complete-kit photograph at `assets/runtime/products/jimmy_wax_complete_care_kit_v01.jpg` as the fallback.

## 2026-10-01 — ST-07 pending-delivery illustration — APPROVED (one-shot)

- Purpose: product-free pending-delivery art for the native Order Details / tracking page.
- References: `master_ui_pack/master_ui_pack.png` for the app's warm dark-luxury direction; `assets/master/states/jimmy_wax_no_connection_v01.png` for restrained sculpted brass on espresso. Both were style references only.
- Prompt: "Use case: stylized-concept. Asset type: a 4:3 pending-delivery illustration displayed inside the native JIMMY WAX order-tracking screen. Create a refined, product-free tracking scene: a single small, neatly wrapped unmarked kraft-paper parcel resting on a dark espresso-mahogany surface, with a restrained antique-gold location-pin medallion set into the parcel top and three subtle gold route dots leading toward it. Quiet dark studio ground, tactile paper grain, restrained sculpted brass details, soft warm top key light, controlled golden edge highlights and deep shadows. Centered horizontal 4:3 composition for a mobile page. No product bottle, pouch, JIMMY WAX product or packaging, shoes, people, vehicle, shipping label, postal logo, readable text, watermark, screen, or extra app icon."
- Inspection: the one-shot render clearly reads as a parcel and location marker, with no malformed brand/product geometry, text or watermark. Its kraft, brass, espresso and mahogany materials align with the Master UI Pack and ST-05 without reproducing either asset.
- Decision: accept v01; keep the generated 1448×1086 PNG as master and optimize a 960×720 WebP runtime derivative. Final paths: `assets/master/states/jimmy_wax_tracking_pending_v01.png` and `assets/runtime/states/jimmy_wax_tracking_pending_v01.webp`.

## 2026-10-01 — FND-CAND-07 dedicated splash backdrop — REJECTED (one-shot)

- Purpose: a distinct portrait background behind native splash branding and the authentic source-photo product hero.
- References: `master_ui_pack/master_ui_pack.png` for visual language and `assets/master/backgrounds/jimmy_wax_brand_surface_v01.png` for material reference only; no phone UI or product was to be reproduced.
- Prompt: "Use case: stylized-concept. Asset type: dedicated portrait backdrop for the JIMMY WAX Flutter splash screen; this image sits behind native wordmark text and a separate, unaltered source-photo hero panel. Create a quiet premium leather-care studio: near-black espresso wall with softly graduated mahogany warmth, a low dark walnut tabletop across the bottom quarter, restrained warm amber light grazing the far-left edge. Background/materials only, no objects. Photorealistic high-end editorial backdrop with low-contrast natural texture. Vertical portrait 3:4; keep the upper center calm and dark for native branding and the middle/lower center uncluttered behind the authentic Flutter photo. No product, shoes, packaging, people, text, logo, UI, watermark, glitter, strong embossed pattern, crosshatch or reptile grain."
- Inspection against the Master UI Pack and FND-01: the one-shot output remained product-free and typo-free, but it was nearly a duplicate of FND-01's leather wall/tabletop composition and retained conspicuous directional grain. It did not provide a distinct splash treatment.
- Decision: reject and do not copy into the repository or integrate. No second generation/edit was made, following the owner's one-shot/no-retry instruction. Keep the existing FND-01 behind the original, authentic product photograph.

## 2026-10-01 — BAN-01 “SHINE THAT LASTS” home hero — INTEGRATED, SCREEN QA PENDING

- Purpose: replace the first home-carousel slide's plain Flutter headline with a complete campaign image carrying designer typography and rich mahogany/leather-care art.
- References: `master_ui_pack/master_ui_pack.png` for the editorial serif, warm ivory/champagne palette and composition; `assets/DSC06360.jpg` as the source of truth for the real bottle, cap, label, character art, shoe and cloth.
- First render: exact campaign copy and strong overall composition, but packaging details and copy spacing did not clear the owner's source-fidelity/spacing bar. It was not shipped.
- One focused spacing revision: retained the liked art direction and used the original product photo as a reference. The revised render has more separation between headline, divider and supporting copy. Copy checked exactly: “SHINE / THAT LASTS” and “Premium Care for / Every Step.” The visible package silhouette/cap, navy-and-gold label, mascot, and key marks “JIMMY WAX,” “TWINKLE SHINE,” and “LEATHER POLISH” were checked against the source. No additional campaign text, CTA, watermark or interface is present.
- Decision: accept v01 for integration; controls remain native Flutter. Responsive in-app screenshot review is still pending before changing this entry to final PASS.
- Master: `assets/master/banners/jimmy_wax_home_hero_shine_that_lasts_v01.png` (1536×1024). Optimized runtime: `assets/runtime/banners/jimmy_wax_home_hero_shine_that_lasts_v01.jpg` (1200×800, 231 KB).

## 2026-10-01 — SPL-01 full-bleed splash scene — INTEGRATED, SCREEN QA PENDING

- Purpose: replace the boxed product tile and copy-heavy splash with one edge-to-edge image and the JIMMY WAX wordmark only.
- Source: `assets/DSC06202.jpg` from the owner's original product photographs. No generative edits were applied; only a 1200×800 quality-90 JPEG runtime resize was made.
- Integration: `SplashScreen` now paints the source photo full-bleed with a restrained dark scrim and native wordmark. Slogan, subtitle, boxed image, and loading bar were removed.
- Responsive screenshot verification is pending.
## 2026-10-01 — BAN-02 Complete Leather Care

- Source truth: `assets/DSC06211.jpg`.
- Built-in ImageGen, reference-based campaign generation.
- Approved exact in-image copy: `JIMMY WAX / COMPLETE / LEATHER CARE / EVERYTHING YOUR SHOES NEED`.
- Master: `assets/master/banners/jimmy_wax_home_hero_complete_leather_care_v01.png`.
- Runtime: `assets/runtime/banners/jimmy_wax_home_hero_complete_leather_care_v01.jpg`.
- Integrated into carousel slide 2; screen QA pending fresh preview build.

## 2026-10-01 — BAN-03 Restore. Protect. Shine.

- Source truth: `assets/DSC06309.jpg`.
- Built-in ImageGen, reference-based campaign generation.
- Approved exact in-image copy: `JIMMY WAX / RESTORE. / PROTECT. / SHINE. / PREMIUM LEATHER CARE`.
- Master: `assets/master/banners/jimmy_wax_home_hero_restore_protect_shine_v01.png`.
- Runtime: `assets/runtime/banners/jimmy_wax_home_hero_restore_protect_shine_v01.jpg`.
- Integrated into carousel slide 3; screen QA pending fresh preview build.

## 2026-10-06 — SPL-02 portrait splash reconstruction — INTEGRATED

- Purpose: restore the master UI pack's portrait shoes-left/bottle-right opening composition, replacing the wide product-photo strip and blurred duplicate backdrop.
- Method: built-in ImageGen, reference-based reconstruction from the first splash panel in `master_ui_pack/master_ui_pack.png`. The montage is 1536 × 1024; its isolated splash interior is only approximately 260 × 525 pixels. A separate full-resolution portrait original was not found in the inspected pack/repository.
- Generation brief: reconstruct the shoes-left, bottle-right amber studio composition from the montage; remove only baked UI text and the page indicator; keep the upper 35% calm and dark for native branding; add no new objects.
- Provenance: this is generated promotional splash artwork, **not the exact original image or an unaltered product photograph**. It must not replace authoritative catalog photography or supply product/business data.
- Preserved ImageGen output: `assets/master/backgrounds/jimmy_wax_splash_portrait_v02.png` (853 × 1844).
- Optimized runtime: `assets/runtime/backgrounds/jimmy_wax_splash_portrait_v02.webp` (853 × 1844, 208,068 bytes).
- Integration: `SplashScreen` paints the portrait scene and draws the wordmark, product-line copy and gold line natively. Portrait layout uses a right-aligned cover crop; landscape uses containment with branding beside the image. The opening runs once and respects reduced-motion settings.
- Asset mapping and superseded choices: `docs/SPLASH_AND_MOTION_ASSET_MAP_2026-10-06.md`. Native QA results and final build identification are recorded separately; no photographic-exactness claim is made here.


## 2026-10-08 — BLUE-02 tactile blue studio light — INTEGRATED

- Built-in ImageGen with the original brown brand texture and DSC06311.jpg ribbon photograph as references.
- Decorative full-frame blue leather material, fine grain, soft upper-left rays and cobalt reflections; no products, objects or text.
- Master: assets/master/backgrounds/jimmy_wax_blue_leather_light_v02.png.
- Runtime: assets/runtime/backgrounds/jimmy_wax_blue_leather_light_v02.webp (720 x 1279; 306,900 bytes).
- Full prompt, references and runtime treatment: docs/design/BLUE_STUDIO_LIGHT_PROMPT_2026-10-08.md.
- Flutter paints the native finite light pass; the generated material contains no baked motion or UI. Native QA and APK identification recorded separately.
