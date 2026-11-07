# Jimmy Wax motion and engagement — 2026-10-05

The existing espresso, champagne-gold, product-photography and mascot design remains the visual foundation. Motion follows browsing, shopping state and care-guide progress.

| Moment | Behavior | Timing |
| --- | --- | --- |
| Home arrival | Campaign reveals with a short fade and rise | 360 ms |
| Home browsing | Benefits, customer stories and care ritual reveal once as they enter their scroll viewport | 360 ms |
| Product saved/removed | Heart crossfades and briefly responds in scale; tooltip reflects the real wishlist state | 160/280 ms |
| Product added | The existing cart's quantity change triggers an inline “✓ Added” confirmation; returns to Add after 1.4 seconds | 180 ms label transition |
| Cart quantity changes | Badge count transitions without moving the navigation layout | 240 ms |
| Care discovery | Clean/Apply/Buff photography and native copy transition together; Next action explores the following step | 320 ms |
| Following the guide | Progress and next unfinished step stay visible above the shopping action; checked step numbers transition into checks | 280/220 ms |
| Guide completed | Existing mascot celebration reveals when reached | Existing mascot animation + 360 ms reveal |
| Product gallery | Thumbnail navigation honors the reduced-motion preference | 260 ms or immediate |

Shopping feedback reads the existing cart and wishlist. It follows a successful local state change. Guide progress derives from the customer's checked steps for the current visit. It is an educational checklist, not proof of a physical application result.

Reveals remove their scroll listeners after playing. Animations are finite. The existing tab TickerMode pauses inactive pages. Repaint boundaries isolate the revealed sections. Cart-confirmation timers and animation controllers are disposed with their widgets.

Reduced-motion preferences produce immediate section visibility, immediate state transitions and a stationary wishlist icon. Buttons, selectors and next-step controls remain available through normal taps and keyboard focus.

## Validation

- Full Flutter regression suite: **63 passed, 1 live-backend test skipped**.
- New tests verify confirmation only when the matching product's cart quantity increases, confirmation reset/disposal, viewport-triggered one-time reveal, reduced-motion behavior and ritual next-step navigation.
- Existing checks cover phone widths, 1.4× text, short landscape sheets, catalog behavior, authentication, cart, wishlist, guide navigation, checkout, order/tracking and profile.
- Final Dart analysis: **No issues found**.
- Final web release and Android profile APK builds succeeded.
- Browser verification confirmed inline cart confirmation, wishlist selection, ritual step navigation, pinned checklist progress, completion celebration and undoing a completed step. The care flow was checked at 390 × 844; the temporary viewport override was reset afterward.
- Visual evidence: `motion-care-complete.jpg`. The running preview was returned to Home for review.
- Preview build uses ENABLE_PREVIEW_CATALOG=true. Real backend/SMS/payment and device frame-rate validation remain separate from this UI pass. The earlier emulator instability is recorded in APP_AUDIT_2026-10-05.md.

## Review route

Open http://127.0.0.1:5592/. Scroll Home, save/add a Best Seller, use Categories and add an item there, then return Home and explore the Care Ritual. Open Follow the guide and check/uncheck the steps while watching the pinned progress.
