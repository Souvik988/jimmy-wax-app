import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/product_card_style.dart';
import '../../core/ui/app_motion.dart';
import '../../core/ui/gold_button.dart';
import '../mascot/mascot_view.dart';
import 'phone_sign_in_screen.dart' show authRoutePrefix;

/// Confirmation shown after a successful sign-in. It never blocks: both
/// actions are available immediately and both return the customer to the
/// screen that started the flow, with their account already active (the app
/// shell merges any guest cart on the sign-in event).
class SignInSuccessScreen extends StatelessWidget {
  const SignInSuccessScreen({super.key, this.openTab});

  /// Opens a tab of the store shell (0 Home, 1 Categories). When null the
  /// flow was started from a context without a shell and only "Start Shopping"
  /// is offered.
  final ValueChanged<int>? openTab;

  void _finish(BuildContext context, {int? tab}) {
    Navigator.of(context).popUntil(
      (route) => !(route.settings.name?.startsWith(authRoutePrefix) ?? false),
    );
    if (tab != null) openTab?.call(tab);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // The back gesture ends the flow instead of returning to the OTP screen.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish(context);
      },
      child: Scaffold(
        backgroundColor: MascotSceneArt.signedIn.scrimColor,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final actions = ScrollReveal(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // The headline is part of the supplied artwork; this keeps the
                  // confirmation announced to screen readers when the page opens.
                  Semantics(
                    key: const ValueKey('signed-in-title'),
                    header: true,
                    liveRegion: true,
                    label: 'You’re in! Welcome back to Jimmy Wax',
                    child: SizedBox.shrink(),
                  ),
                  GoldButton(
                    pill: true,
                    shine: true,
                    expand: true,
                    label: 'Start Shopping  →',
                    onTap: () => _finish(context),
                  ),
                  if (openTab != null)
                    TextButton(
                      onPressed: () => _finish(context, tab: 1),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 56),
                      ),
                      child: const Text(
                        'Explore Care Kits  →',
                        style: TextStyle(
                          fontSize: 16,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ),
            );
            if (constraints.maxWidth > constraints.maxHeight * 1.1) {
              // Keep the entire portrait composition in a wide viewport;
              // stretching it to the landscape width would crop Jimmy's face.
              return SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: Image.asset(
                        MascotSceneArt.signedIn.asset,
                        fit: BoxFit.contain,
                        semanticLabel: MascotSceneArt.signedIn.label,
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Column(
                          children: [
                            Text(
                              'Welcome back',
                              style: Theme.of(context).textTheme.headlineSmall,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            const Text(
                              'Your next great shine starts here.',
                              style: TextStyle(
                                color: ProductCardStyle.secondary,
                                height: 1.4,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            actions,
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }
            return MascotScene(
              art: MascotSceneArt.signedIn,
              child: SceneContent(children: [actions]),
            );
          },
        ),
      ),
    );
  }
}
