import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/data/otp_failure.dart';
import '../../core/data/store_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/ui/gold_button.dart';
import '../mascot/mascot_view.dart';
import 'otp_code_field.dart';
import 'phone_sign_in_screen.dart' show authRoutePrefix;
import 'sign_in_success_screen.dart';

/// Six-digit code verification with resend countdown, edit-number, pending,
/// wrong/expired-code, rate-limit and offline states.
class OtpVerificationScreen extends StatefulWidget {
  const OtpVerificationScreen({
    super.key,
    required this.repository,
    required this.e164Phone,
    this.resendSeconds = 30,
    this.openTab,
    this.demoHint,
  });

  /// Development/preview only.
  final String? demoHint;

  final StoreRepository repository;
  final String e164Phone;

  /// Cooldown before another code can be requested.
  final int resendSeconds;
  final ValueChanged<int>? openTab;

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final controller = TextEditingController();
  final focusNode = FocusNode();
  Timer? _ticker;
  late int secondsLeft = widget.resendSeconds;
  bool verifying = false;
  bool resending = false;
  String? error;
  String? notice;

  bool get complete => controller.text.length == 6;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _ticker?.cancel();
    secondsLeft = widget.resendSeconds;
    if (secondsLeft <= 0) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => secondsLeft = secondsLeft - 1);
      if (secondsLeft <= 0) timer.cancel();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    controller.dispose();
    focusNode.dispose();
    super.dispose();
  }

  String get _countdownLabel {
    final m = (secondsLeft ~/ 60).toString().padLeft(2, '0');
    final s = (secondsLeft % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _verify() async {
    if (verifying || resending) return;
    if (!complete) {
      setState(() => error = 'Enter all 6 digits of your code.');
      return;
    }
    setState(() {
      verifying = true;
      error = null;
      notice = null;
    });
    try {
      await widget.repository.verifyPhoneOtp(widget.e164Phone, controller.text);
      if (!mounted) return;
      unawaited(
        Navigator.of(context).pushReplacement<void, void>(
          MaterialPageRoute(
            settings: const RouteSettings(name: '${authRoutePrefix}success'),
            builder: (_) => SignInSuccessScreen(openTab: widget.openTab),
          ),
        ),
      );
    } on OtpFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        error = otpFailureMessage(failure);
        if (failure.kind == OtpFailureKind.invalidCode ||
            failure.kind == OtpFailureKind.expired) {
          controller.clear();
        }
      });
      focusNode.requestFocus();
    } catch (_) {
      if (mounted) {
        setState(
          () => error = otpFailureMessage(
            const OtpFailure(OtpFailureKind.unknown),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => verifying = false);
    }
  }

  Future<void> _resend() async {
    if (verifying || resending || secondsLeft > 0) return;
    setState(() {
      resending = true;
      error = null;
      notice = null;
    });
    try {
      await widget.repository.requestPhoneOtp(widget.e164Phone);
      if (!mounted) return;
      controller.clear();
      setState(() => notice = 'We sent you a new code.');
      _startCountdown();
      focusNode.requestFocus();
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
      if (mounted) setState(() => resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final busy = verifying || resending;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back',
          onPressed: busy ? null : () => Navigator.of(context).pop(),
        ),
      ),
      body: MascotScene(
        art: MascotSceneArt.otp,
        child: SceneContent(
          pinned: GoldButton(
            pill: true,
            expand: true,
            label: verifying ? 'Verifying…' : 'Verify & Continue  →',
            onTap: busy ? null : () => unawaited(_verify()),
          ),
          children: [
            Semantics(
              header: true,
              child: Text.rich(
                const TextSpan(
                  children: [
                    TextSpan(
                      text: 'OTP ',
                      style: TextStyle(color: AppColors.champagne),
                    ),
                    TextSpan(text: 'Verification'),
                  ],
                ),
                textAlign: TextAlign.center,
                style: theme.textTheme.displaySmall?.copyWith(fontSize: 32),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            const Text('We sent a 6-digit code to'),
            const SizedBox(height: 4),
            Text(
              maskPhone(widget.e164Phone),
              key: const ValueKey('masked-phone'),
              style: const TextStyle(
                color: AppColors.champagne,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (widget.demoHint != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Text(
                  widget.demoHint!,
                  key: const ValueKey('demo-hint'),
                  style: const TextStyle(
                    color: AppColors.champagne,
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            OtpCodeField(
              controller: controller,
              focusNode: focusNode,
              enabled: !busy,
              hasError: error != null,
              onChanged: (_) => setState(() => error = null),
              onSubmitted: () => unawaited(_verify()),
            ),
            if (error != null || notice != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    error ?? notice!,
                    key: ValueKey(error != null ? 'otp-error' : 'otp-notice'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: error != null
                          ? AppColors.error
                          : AppColors.champagne,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.xs),
            if (secondsLeft > 0)
              Semantics(
                label: 'You can request a new code in $secondsLeft seconds',
                child: ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(text: 'Resend in '),
                          TextSpan(
                            text: _countdownLabel,
                            style: const TextStyle(
                              color: AppColors.champagne,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      key: const ValueKey('resend-countdown'),
                    ),
                  ),
                ),
              )
            else
              TextButton(
                key: const ValueKey('resend-code'),
                onPressed: busy ? null : () => unawaited(_resend()),
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                child: Text(resending ? 'Sending…' : 'Resend code'),
              ),
            TextButton.icon(
              key: const ValueKey('edit-phone'),
              onPressed: busy ? null : () => Navigator.of(context).pop(),
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Edit phone number'),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            ),
          ],
        ),
      ),
    );
  }
}
