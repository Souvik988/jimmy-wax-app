# Jimmy Wax ribbon blue palette — 8 October 2026

## Reference and sampling

Visual reference supplied by the user: `C:/Users/MSI/Downloads/DSC06311.jpg` (883 × 539 pixels). It shows the brand's gold mark on a blue satin ribbon around the product cloth. The photograph establishes the hue family and reflective character; it is not used as a repeating background texture.

The original has been preserved inside the project at `docs/design/references/jimmy_wax_metallic_blue_ribbon.jpg`. A SHA-256 comparison confirms this repository reference and the supplied original are identical.

Sampling used Pillow on the original RGB JPEG. A mask selected blue pixels with HSV hue between 0.53 and 0.69, saturation greater than 0.55, and blue channel greater than 30. This excluded the warm cloth and gold lettering. There were 89,244 selected pixels. Pixels were ordered by HSV value; each reported colour is the per-channel median in a small window around that value percentile. These are representative image samples, not a claim about the ribbon's physical ink specification.

| Ribbon region | Value percentile | Sampled colour |
| --- | ---: | --- |
| Deep shadow | 5 | `#041932` |
| Shadow | 15 | `#031D3F` |
| Dark blue | 25 | `#02204E` |
| Blue body | 40 | `#012A68` |
| Blue body | 50 | `#033578` |
| Cobalt light | 65 | `#064D99` |
| Reflection | 80 | `#2A6EBC` |
| Reflection | 90 | `#4A84D1` |
| Bright reflection | 95 | `#4E93DF` |

## Implemented visible blue UI palette

The implemented semantic colours preserve the photograph's navy/cobalt identity while making the page visibly blue. The brighter sampled reflection is reserved for a restrained sheen, rather than used as a full-strength background behind text. This report was checked against `app_colors.dart`, `app_surface.dart`, `app_backdrop.dart` and `StatusPill` in `main.dart`.

| Semantic role | Implemented colour |
| --- | --- |
| Deep ink | `#041932` |
| Page foundation | `#062A52` |
| Maximum full-strength background reflection | `#124378` |
| Surface | `#0B2E57` |
| Elevated surface | `#10365F` |
| Sheet/dialog surface | `#163D67` |
| Surface reflection source, mixed at 9% | `#4E93DF` |
| Canvas reflection layer, maximum alpha 5/255 | `0x054E93DF` |
| Primary text, retained | `#FFF9F1` |
| Cream, retained | `#FFF6E8` |
| Gold, retained | `#E7B54A` |
| Champagne, retained | `#F6D98B` |
| Secondary text | `#C4CCD7` |
| Subtle text | `#B1C3D6` |
| Success, same green family with more lightness | `#85D69B` |
| Error, same red family with more lightness | `#FF9690` |

Existing gold actions and cream inputs remain complementary to the blue. The new secondary text is a cool pearl that belongs to the ribbon palette. Original product photographs and supplied promotional artwork should retain their original pixels.

## Contrast verification

Ratios use WCAG relative luminance: sRGB channels are linearised, luminance is `0.2126 R + 0.7152 G + 0.0722 B`, and the ratio is `(lighter + 0.05) / (darker + 0.05)`. The minimum target for normal active text is 4.5:1. Interpolated/composited channels are kept unrounded when calculating luminance; displayed hex values for those colours are approximate 8-bit equivalents.

| Background | Primary text | Cream | Gold | Champagne | Secondary | Subtle | Success | Error |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Page `#062A52` | 13.74 | 13.42 | 7.60 | 10.42 | 8.88 | 7.97 | 8.28 | 6.86 |
| Surface `#0B2E57` | 13.01 | 12.71 | 7.20 | 9.86 | 8.40 | 7.55 | 7.84 | 6.49 |
| Elevated `#10365F` | 11.70 | 11.43 | 6.48 | 8.87 | 7.56 | 6.79 | 7.05 | 5.84 |
| Sheet/dialog `#163D67` | 10.58 | 10.33 | 5.85 | 8.02 | 6.83 | 6.14 | 6.37 | 5.28 |
| Background peak `#124378` | 9.56 | 9.33 | 5.29 | 7.25 | 6.17 | 5.55 | 5.76 | 4.77 |
| Canvas conservative composited peak `#13457A` | 9.34 | 9.12 | 5.17 | 7.08 | 6.03 | 5.42 | 5.62 | **4.66** |
| Surface with 9% reflection `#113763` | 11.45 | 11.18 | 6.33 | 8.68 | 7.40 | 6.64 | 6.90 | 5.71 |
| Elevated with 9% reflection `#163E6B` | 10.34 | 10.10 | 5.72 | 7.84 | 6.68 | 6.00 | 6.23 | 5.16 |
| Sheet/dialog with 9% reflection `#1B4572` | 9.41 | 9.19 | 5.21 | 7.13 | 6.08 | 5.46 | 5.67 | 4.69 |

All listed implemented roles pass at the brightest intended surface and page stops. The limiting case is error text over the conservative canvas composition, at **4.659530:1**. The sheet/dialog reflection gives **4.694900:1**. Further lightening behind error copy requires a fresh calculation.

The page uses two native gradients. The opaque canvas has stops `#062A52 → #124378 → #0B2E57 → #062A52`. A separate bounded reflection has transparent endpoints and maximum `0x054E93DF`, or approximately 1.96% alpha. The conservative bound assumes the brightest canvas stop and brightest reflection coincide, even though the gradient directions differ. Alpha compositing at that bound gives RGB `(19.1764706, 68.5686275, 122.0196078)`, approximately `#13457A`. Every actual canvas point is bounded by this maximum in each colour channel.

### Highlight composition constraint

The reflection mix **replaces** the previous `AppSurface` 4.5% white top highlight. It must not be stacked with that white highlight behind active text.

Stacking both on the sheet/dialog gives approximately `#254D78`; error contrast then falls to **4.15:1**. A corner sheen using the 9% reflection already counts toward this surface maximum. Additional shine layers must not add to it behind functional text.

### Status pill composition

The implemented `StatusPill` uses opaque champagne text (`#F6D98B`) over a 17% gold fill (`#E7B54A`). Because this fill is translucent, the underlying native surface is included in the contrast calculation.

| Underlying surface | Approximate resulting pill fill | Champagne contrast |
| --- | --- | ---: |
| Base canvas `#062A52` | `#2C4251` | 7.621178:1 |
| Conservative composited canvas maximum | `#375872` | **5.451419:1** |
| Base raised surface `#10365F` | `#354C5B` | 6.547510:1 |
| Raised surface with 9% blue reflection | `#395365` | **5.883951:1** |
| Sheet/dialog with 9% blue reflection | `#3E586B` | **5.423720:1** |

Champagne passes all these compositions. Gold text would produce only 3.96–4.29:1 at the brighter composited stops, so the implemented champagne foreground is necessary for normal-size pill labels. The listed ratios retain the unrounded fill compositing channels.

### Remaining implementation checks

- A foreground with extra opacity is not covered by the opaque token ratios above; calculate its composite or inspect its specific use.
- Gold outlines with low opacity are decorative. Essential control boundaries and focus cues need their own non-text contrast check.
- Approved imagery may have local contrast that differs from the native background; keep native text in its established scrim or separate surface.
- Visually inspect Home, Categories, product details, Cart, Orders, Profile, sheets, inputs and empty states on the Android emulator. This report verifies palette arithmetic, not native rendering or complete accessibility.

## Material treatment

Use a continuous navy-to-cobalt page gradient with a narrow diagonal reflection band that feels like satin. Keep card lighting consistent and quieter than the page atmosphere. Avoid repetitive animated full-screen shimmer; preserve existing reduced-motion behaviour and interaction-led animation. Warm studio imagery can remain warm inside blue framing, with gold providing the link between the two.
