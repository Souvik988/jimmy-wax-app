# Discovery assets — 6 October 2026

Historical import record: the UI choices below were superseded later on 6 October. The circular v02 assets remain preserved, while current Home/discovery components use rectangular regions of the original category artwork; the full mascot header and a reconstructed portrait splash are documented in [Splash and motion asset map](SPLASH_AND_MOTION_ASSET_MAP_2026-10-06.md).

Source: `C:/Users/MSI/Downloads/prodoct/`. All five images were inspected individually. The four square product compositions are supplied artwork; `mockup.png` is a layout reference, not an interactive screen or catalog record.

| Original | Preserved original | Runtime asset | Use |
| --- | --- | --- | --- |
| polish.png | assets/master/discovery/category_polish_photo_v02.png | assets/runtime/categories/category_polish_photo_v02.webp | Home Polish shortcut; Leather Polish discovery card |
| care kit.png | assets/master/discovery/category_care_kit_photo_v02.png | assets/runtime/categories/category_care_kit_photo_v02.webp | Home Care Kits shortcut; Cleaning Kit discovery card |
| accesiorus.png | assets/master/discovery/category_accessories_photo_v02.png | assets/runtime/categories/category_accessories_photo_v02.webp | Home Accessories shortcut; Brush & Tools discovery card |
| gift pack.png | assets/master/discovery/category_gift_pack_photo_v02.png | assets/runtime/categories/category_gift_pack_photo_v02.webp | Home Gift Pack shortcut; Gift Packs discovery card |
| mockup.png | assets/master/discovery/discovery_row_reference_v02.png | None | Reference only |

`tool/prepare_discovery_assets.py` preserves originals and produces 640 × 640 WebP runtime versions with full composition and unchanged aspect ratio. Runtime assets total about 257 KB. Masters are outside the registered runtime asset directories and are not bundled into the APK. Source downloads are untouched.

Home uses one supplied circular composition per shortcut, without an additional native gold ring. Discovery cards use the complete composition above native title, computed product count and arrow. One aligned native border and clip define the card.

Sponges and Travel Care retain their existing approved artwork, displayed through native image-region clipping to exclude baked poster frames and labels. Source images remain unchanged. Image coordinates on the 1122 × 1402 originals:

- Sponges: x=60, y=165, width=1002, height=790.
- Travel Care: x=60, y=160, width=1002, height=810.

Splash and category hero reuse `assets/runtime/products/jimmy_wax_splash_scene_v01.jpg`, showing the full 1200 × 800 composition with `BoxFit.contain`. Only the dim, blurred decorative splash backdrop uses a cover crop. Product cards retain their catalog image mapping and use containment; discovery artwork does not replace sellable product identities or supply counts, prices or stock.
