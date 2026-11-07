import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/data/otp_failure.dart';
import '../../core/data/store_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/ui/gold_button.dart';
import '../mascot/mascot_view.dart';
import 'otp_verification_screen.dart';

/// Route-name prefix shared by every screen of the mobile sign-in flow so the
/// flow can be dismissed in one `popUntil` back to wherever it was started.
const authRoutePrefix = 'auth/';

/// Starts the mobile-number sign-in flow. Resolves when the whole flow has
/// been dismissed. The customer is back on the screen that started it, with
/// their session active if verification succeeded.
Future<void> startPhoneSignIn(
  BuildContext context, {
  required StoreRepository repository,
  required void Function(String title, String policyName) openPolicy,
  VoidCallback? onEmailInstead,
  ValueChanged<int>? openTab,
  String? demoHint,
}) => Navigator.of(context).push<void>(
  MaterialPageRoute(
    settings: const RouteSettings(name: '${authRoutePrefix}phone'),
    builder: (_) => PhoneSignInScreen(
      repository: repository,
      openPolicy: openPolicy,
      onEmailInstead: onEmailInstead,
      openTab: openTab,
      demoHint: demoHint,
    ),
  ),
);

/// A country the backend can currently text a code to.
class SignInCountry {
  const SignInCountry(this.name, this.dialCode, this.nationalLength);
  final String name;
  final String dialCode;
  final int nationalLength;
}

/// Only India is enabled: the order and address contracts accept Indian
/// mobile numbers (`^[6-9][0-9]{9}$`).
const supportedCountries = [SignInCountry('India', '+91', 10)];

/// Valid Indian mobile: 10 digits starting 6-9.
bool isValidIndianMobile(String digits) =>
    RegExp(r'^[6-9][0-9]{9}$').hasMatch(digits);

class PhoneSignInScreen extends StatefulWidget {
  const PhoneSignInScreen({
    super.key,
    required this.repository,
    required this.openPolicy,
    this.onEmailInstead,
    this.openTab,
    this.demoHint,
  });

  /// Development/preview only: names the demo phone and code.
  final String? demoHint;

  final StoreRepository repository;
  final void Function(String title, String policyName) openPolicy;
  final VoidCallback? onEmailInstead;
  final ValueChanged<int>? openTab;

  @override
  State<PhoneSignInScreen> createState() => _PhoneSignInScreenState();
}

class _PhoneSignInScreenState extends State<PhoneSignInScreen> {
  final controller = TextEditingController();
  final focusNode = FocusNode();
  SignInCountry country = supportedCountries.first;
  bool sending = false;
  String? error;

  String get digits => controller.text.replaceAll(RegExp(r'\D'), '');
  String get e164 => '${country.dialCode}$digits';

  @override
  void dispose() {
    controller.dispose();
    focusNode.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (sending) return;
    if (!isValidIndianMobile(digits)) {
      setState(() => error = 'Enter a valid 10-digit mobile number.');
      return;
    }
    setState(() {
      sending = true;
      error = null;
    });
    try {
      await widget.repository.requestPhoneOtp(e164);
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          settings: const RouteSettings(name: '${authRoutePrefix}otp'),
          builder: (_) => OtpVerificationScreen(
            repository: widget.repository,
            e164Phone: e164,
            openTab: widget.openTab,
            demoHint: widget.demoHint,
          ),
        ),
      );
    } on OtpFailure catch (failure) {
      if (mounted) setState(() => error = otpFailureMessage(failure));
    } catch (_) {
      if (mounted) {
        setState(
          () => error = otpFailureMessage(
            const OtpFailure(OtpFailureKind.unknown),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _pickCountry() async {
    final picked = await showModalBottomSheet<SignInCountry>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Text(
                'Select country',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
              ),
            ),
            for (final item in supportedCountries)
              ListTile(
                title: Text(item.name),
                trailing: Text(item.dialCode),
                selected: item == country,
                selectedColor: AppColors.gold,
                onTap: () => Navigator.pop(context, item),
              ),
            const Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: Text(
                'More countries will be added when delivery expands.',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
    if (picked != null && mounted) setState(() => country = picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: 'Close',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: MascotScene(
        art: MascotSceneArt.welcome,
        child: SceneContent(
          children: [
            Semantics(
              header: true,
              child: Text.rich(
                const TextSpan(
                  children: [
                    TextSpan(text: 'Welcome to\n'),
                    TextSpan(
                      text: 'Jimmy Wax',
                      style: TextStyle(color: AppColors.champagne),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
                style: theme.textTheme.displaySmall?.copyWith(
                  height: 1.12,
                  fontSize: 32,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'Enter your mobile number to continue',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              decoration: BoxDecoration(
                color: AppColors.espresso.withValues(alpha: .78),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: error != null
                      ? AppColors.error
                      : AppColors.gold.withValues(alpha: .75),
                  width: 1.4,
                ),
              ),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: 'Country code ${country.dialCode}, ${country.name}',
                    child: InkWell(
                      key: const ValueKey('country-selector'),
                      borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(24),
                      ),
                      onTap: _pickCountry,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: 58,
                          minWidth: 48,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                country.dialCode,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Icon(Icons.keyboard_arrow_down),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 30,
                    color: AppColors.gold.withValues(alpha: .3),
                  ),
                  Expanded(
                    child: Semantics(
                      label: 'Mobile number',
                      textField: true,
                      child: TextField(
                        key: const ValueKey('phone-input'),
                        controller: controller,
                        focusNode: focusNode,
                        enabled: !sending,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [
                          AutofillHints.telephoneNumberNational,
                        ],
                        inputFormatters: [_IndianMobileFormatter()],
                        style: const TextStyle(fontSize: 20),
                        decoration: const InputDecoration(
                          hintText: '98765 43210',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                        ),
                        onChanged: (_) {
                          if (error != null) setState(() => error = null);
                        },
                        onSubmitted: (_) => unawaited(_continue()),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    error!,
                    key: const ValueKey('phone-error'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
              ),
            if (widget.demoHint != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Text(
                  widget.demoHint!,
                  key: const ValueKey('demo-hint'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.champagne,
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            GoldButton(
              pill: true,
              expand: true,
              label: sending ? 'Sending code…' : 'Continue  →',
              onTap: sending ? null : () => unawaited(_continue()),
            ),
            if (widget.onEmailInstead != null)
              TextButton(
                onPressed: sending ? null : widget.onEmailInstead,
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                child: const Text('Use email instead'),
              ),
            const SizedBox(height: AppSpacing.xs),
            _ConsentText(openPolicy: widget.openPolicy),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }
}

class _ConsentText extends StatefulWidget {
  const _ConsentText({required this.openPolicy});
  final void Function(String title, String policyName) openPolicy;

  @override
  State<_ConsentText> createState() => _ConsentTextState();
}

class _ConsentTextState extends State<_ConsentText> {
  late final TapGestureRecognizer terms = TapGestureRecognizer()
    ..onTap = () => widget.openPolicy('Terms', 'Terms of Service');
  late final TapGestureRecognizer privacy = TapGestureRecognizer()
    ..onTap = () => widget.openPolicy('Privacy', 'Privacy Policy');

  @override
  void dispose() {
    terms.dispose();
    privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 12, color: AppColors.muted, height: 1.5);
    final link = style.copyWith(
      color: AppColors.champagne,
      decoration: TextDecoration.underline,
    );
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          const TextSpan(text: 'By continuing, you agree to our '),
          TextSpan(text: 'Terms of Service', style: link, recognizer: terms),
          const TextSpan(text: ' and '),
          TextSpan(text: 'Privacy Policy', style: link, recognizer: privacy),
          const TextSpan(text: '.'),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}

/// Keeps digits only, caps at 10 and groups as `98765 43210`.
class _IndianMobileFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final previous = oldValue.text.replaceAll(RegExp(r'\D'), '');
    // A full number ignores further typed digits instead of shifting them in.
    if (previous.length >= 10 &&
        digits.length > previous.length &&
        digits.startsWith(previous)) {
      return oldValue;
    }
    // Pasted "+91 98765 43210" / "091…": keep the national 10 digits.
    if (digits.length > 10 && digits.startsWith('91')) {
      digits = digits.substring(2);
    } else if (digits.length > 10 && digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    if (digits.length > 10) digits = digits.substring(0, 10);
    final text = digits.length > 5
        ? '${digits.substring(0, 5)} ${digits.substring(5)}'
        : digits;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
