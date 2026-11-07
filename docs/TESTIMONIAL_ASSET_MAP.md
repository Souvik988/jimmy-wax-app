# Testimonial asset map

The testimonial pack was inspected before implementation. The home section is inserted after **Why JIMMY WAX** and its benefit row, before the existing promotion cards. Cards, review copy, names, locations, carousel behavior and pagination are native Flutter so that future review data can replace the current presentation safely.

| Pack asset | Role in the app |
| --- | --- |
| `01_testimonial_background.png` | Decorative hero backdrop |
| `02_testimonial_title_block.png` | Brand title lock-up |
| `03`–`06_testimonial_card_*.png` | Visual reference only; not used as flattened UI |
| `07_testimonial_card_blank.png` | Visual reference for native card shell |
| `08`–`11_avatar_*.png` | Review-customer avatars |
| `12_five_star_row.png` | Five-star visual treatment |
| `13_gold_divider.png` | Reference for native divider treatment |
| `14`–`15_nav_arrow_*.png` | Reference for native carousel controls |
| `16_pagination_dots.png` | Reference for native pagination states |
| `17_avatar_gold_frame.png` | Reference for the native avatar frame |
| `18_section_underline.png` | Incorporated in the supplied title lock-up |
| `19_quote_mark.png` | Reference for the native review quotation treatment |
| `20_reference_full_section.png` | Full visual source of truth; not shipped as a flattened screen |

Final runtime path: `assets/runtime/testimonials/`.
# Final approved hero update

`C:/Users/MSI/Downloads/Premium Shoe Care_ What Customers Say.png` is now the sole upper hero artwork, including its approved embedded typography. Its unaltered 1672 × 941 composition is optimized as `assets/runtime/testimonials/jimmy_wax_testimonial_hero.webp` (quality 92, approximately 183 KB).

The section preserves the source aspect ratio, overlaps the native carousel by 30 px on phone, and continues into a dark-brown gradient. The older background/title assets remain archived in the pack and are no longer rendered. Stars, review text, names, carousel and pagination are native Flutter widgets. The supplied customer stories remain design-reference data rather than verified backend reviews.
