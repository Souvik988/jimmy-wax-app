# Jimmy Wax blue studio light — 8 October 2026

The previous blue canvas looked flat. The new app-wide material uses a purpose-made ribbon-blue leather texture, soft top-left studio rays, darker lower-right falloff and restrained reflected highlights on shared cards. A single 1.8-second satin light passes over the background after entry, tab selection or a vertical drag; it never loops. The backdrop is cached behind app content, excludes pointer/semantics, pauses when backgrounded and respects reduced motion.

Source: `lib/core/theme/app_backdrop.dart`, `lib/core/theme/app_surface.dart`, `lib/main.dart`. Asset and ImageGen prompt: `docs/design/BLUE_STUDIO_LIGHT_PROMPT_2026-10-08.md`.

Final preview APK: `build/app/outputs/flutter-apk/jimmy-wax-blue-studio-light.apk` (108,764,431 bytes). SHA-256: `FD503AAC23A54906BC8A1C98B24D673D61A2029B0BA4D73A159DFD1D1B0A6C94`.

Verification: full Flutter suite 125 passed, 1 live-backend test skipped (`blue-studio-light-final-tests.log`). After the final API deprecation fix, focused motion, reduced-motion, contrast and search checks passed 4/4 (`blue-studio-light-final-motion-tests.log`). Final analyzer returned zero errors or warnings; eight existing style info notices remain in unrelated files (`blue-studio-light-final-analyze.log`). Profile APK built successfully (`blue-studio-light-final-apk-build.log`). Android 16 emulator review at 411 dp and 360 dp captured Home, Categories and Profile (`blue-studio-light-*.png`); final installed app process log showed no fatal exception or RenderFlex/overflow diagnostic (`blue-studio-light-final-android.log`).

Contrast cap: a matrix is applied *after* compositing the texture and all light. Its channel maxima are RGB(22,65,123); the smallest brand text roles were checked against that bound at 4.5:1 or more. The texture is 720 x 1279 WebP, 306,900 bytes, loaded through Flutter's image cache.

This APK is a development preview with four fixture products and demo authentication, not a verified live store. Phone: `+91 9800000001`; preview OTP: `123456`; no real SMS is sent.
