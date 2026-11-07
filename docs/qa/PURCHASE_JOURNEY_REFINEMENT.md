# Jimmy Wax purchase journey — 10 October 2026

The existing blue canvas, product cards, cart store and navigation are retained.
Checkout and order receipts now share the espresso/bronze and gold card material.

## Implemented

- Compact checkout progress, 240 ms stage entrance and a separated primary action.
- Readable 16 sp address inputs; city/state stack with large text.
- Review uses compact address lines, delivery/payment Edit actions, grouped care
  selections and an optional coupon disclosure. Totals remain native and dynamic.
- Success art occupies the upper visual area. The native heading and full-width
  receipt live below it, preventing text/mascot collisions. Entry motion takes
  850 ms and the primary/secondary shopping actions have gold edge reflections.
- Tracking has a warm receipt, an animated current milestone and clearly pending
  future stages. The current repository confirms placement only; the screen
  never simulates shipping or delivery. Grouped variant-aware rows show quantity,
  unit price and line total, followed by the submitted address and payment total.
- The signed-in welcome retains the approved product photograph to its lower
  edge, replacing the early solid-brown scrim. Its shopping action shines.
- Shopping, empty-cart/empty-orders, checkout and order-success actions use the
  shared gold reflection, slowed to 2.4 seconds with a rest between passes.
- Pending submission uses a native gold parcel illustration and indeterminate
  track over the same warm material, lasting only while the request is pending.
- Continue Shopping from cart checkout returns to the shopping tab.

## Correctness

Preview orders previously ignored the selected address and always charged ₹40.
They now capture an immutable submitted address, follow the same shipping policy
as checkout (free at ₹2,000), and receive distinct demo order numbers.

## Verification

- Full Flutter suite: **155 passed, 1 live-backend test intentionally skipped**.
- Layout checks include 360/390/430 dp, 200% text and success/welcome landscape.
- Tests cover grouped quantities, immutable addresses, shipping policy, error
  retries, duplicate submission prevention, reduced motion and actual status.
- Analysis: zero errors/warnings; nine existing informational brace-style notes.
- Android profile preview APK build completed successfully.
- Logs: `purchase-flow-full-tests.txt`, `purchase-flow-analysis.txt`,
  `purchase-flow-apk-build.txt` in this directory.

## Physical Android audit

Pending: the user switched from emulator to an iQOO phone. ADB and Windows USB
inventory currently report no Android device. The phone screenshot confirms USB
debugging enabled; the user reports USB mode is Charging only. File transfer/MTP
or paired wireless debugging is needed before installation and manual auditing.
No native screenshots from this revision or completed physical-phone audit are
claimed by this record.

## Demo build

APK: `build/app/outputs/flutter-apk/jimmy-wax-purchase-flow-polish.apk`.
Phone: **+91 9800000001**, OTP: **123456**. No SMS or real order is sent.
The preview catalog/order data is local and resets when the app restarts.
This preview APK is for review; live fulfilment and release signing require the
production configuration.

### USB driver setup update

The official Vivo ADB driver was extracted from the validly signed EasyShare
Windows installer and installed with Windows PnPUtil. Driver Store entry:
`oem34.inf`, provider `vivo, Inc.`, version `9.0.0.0`; PnPUtil returned exit0.
Windows built-in MTP and WinUSB drivers are already present. The bundled legacy
MTP package and the full EasyShare app were not installed.
An elevated hardware rescan still reports no phone or unknown USB device.
The user tried another port and set default USB configuration to File transfer,
but reports charging only. Physical QA remains pending; wireless debugging
pairing details have been requested. Installation evidence is saved in
`C:\Users\MSI\Downloads\vivo-official-usb-driver\driver-install-result.txt`.
