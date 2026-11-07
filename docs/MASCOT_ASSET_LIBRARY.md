# JIMMY WAX mascot screen reference library

## Purpose

These twelve owner-supplied PNG files define the initial visual direction for the JIMMY WAX mascot, authentication, success, and empty-state experience. They are preserved as source design references. They are not runtime screen images: all screen copy, input fields, OTP boxes, buttons, timers, navigation, prices, order data, and accessibility semantics must be Flutter widgets.

The full-screen mockups include generated packaging, logos, typography, and device frames. Treat those elements as visual inspiration only. When a production screen shows a product, use the approved authentic product photography already registered in the project. Do not reproduce an altered bottle, label, package, or brand mark from a mockup.

## Asset map

| Purpose | Illustration concept | Full screen mockup |
| --- | --- | --- |
| Enter mobile number | `assets/design/mascot/concepts/jimmy_wax_mascot_enter_mobile_number_art_v01.png` | `assets/design/mascot/mockups/jimmy_wax_mascot_enter_mobile_number_screen_v01.png` |
| OTP verification | `assets/design/mascot/concepts/jimmy_wax_mascot_otp_verification_art_v01.png` | `assets/design/mascot/mockups/jimmy_wax_mascot_otp_verification_screen_v01.png` |
| Signed-in success | `assets/design/mascot/concepts/jimmy_wax_mascot_sign_in_success_art_v01.png` | `assets/design/mascot/mockups/jimmy_wax_mascot_sign_in_success_screen_v01.png` |
| Order placed | `assets/design/mascot/concepts/jimmy_wax_mascot_order_success_art_v01.png` | `assets/design/mascot/mockups/jimmy_wax_mascot_order_success_screen_v01.png` |
| Empty cart | `assets/design/mascot/concepts/jimmy_wax_mascot_empty_cart_art_v01.png` | `assets/design/mascot/mockups/jimmy_wax_mascot_empty_cart_screen_v01.png` |
| Empty orders | `assets/design/mascot/concepts/jimmy_wax_mascot_empty_orders_art_v01.png` | `assets/design/mascot/mockups/jimmy_wax_mascot_empty_orders_screen_v01.png` |

All twelve files are 941 × 1672 PNGs. The imported files are exact renamed copies of the owner-supplied files from `C:\Users\MSI\Downloads\screen & images`; the source files remain unchanged.

## Coverage and gaps

The supplied library does not contain separate care-guide or encouragement-screen assets. Build those interfaces with existing approved care-guide photography, native educational UI, and a restrained reusable mascot treatment derived from the accepted mascot system. Do not invent new product packaging. A resend-code state is a native OTP screen state, using the OTP artwork as reference plus native timer, edit-number, resend, loading, and error controls.

## Production rule

The repository must not bundle the 12 full-screen source concepts in the release application merely because they are present in `assets/design/`. The production implementation must create optimized, purpose-specific runtime mascot art only after visual review, store it in `assets/runtime/mascot/`, register it in `pubspec.yaml` and the asset manifest, and keep all interactive UI native.
