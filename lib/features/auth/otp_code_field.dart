import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';

/// Six-digit one-time-code input.
///
/// One real [TextField] (so system autofill via [AutofillHints.oneTimeCode],
/// paste and the numeric keyboard all work natively) is laid over six drawn
/// boxes. Focus "moves" because the boxes simply reflect the field's text.
/// Digits are never logged and never rendered into an image.
class OtpCodeField extends StatelessWidget {
  const OtpCodeField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.hasError = false,
    this.length = 6,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSubmitted;
  final bool enabled;
  final bool hasError;
  final int length;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([controller, focusNode]),
    builder: (context, _) {
      final text = controller.text;
      final focused = focusNode.hasFocus;
      return Semantics(
        container: true,
        label: 'Verification code, $length digits',
        value: '${text.length} of $length digits entered',
        child: SizedBox(
          height: 60,
          child: Stack(
            children: [
              ExcludeSemantics(
                child: Row(
                  children: [
                    for (var i = 0; i < length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: _Box(
                          digit: i < text.length ? text[i] : null,
                          active:
                              focused &&
                              enabled &&
                              i ==
                                  (text.length < length
                                      ? text.length
                                      : length - 1),
                          error: hasError,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Positioned.fill(
                child: TextField(
                  key: const ValueKey('otp-code-input'),
                  controller: controller,
                  focusNode: focusNode,
                  enabled: enabled,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  enableSuggestions: false,
                  autocorrect: false,
                  showCursor: false,
                  maxLength: length,
                  buildCounter:
                      (
                        _, {
                        required currentLength,
                        required isFocused,
                        maxLength,
                      }) => null,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(length),
                  ],
                  // The text itself is drawn by the boxes; keep the field
                  // invisible but fully interactive (tap, long-press paste).
                  style: const TextStyle(color: Colors.transparent),
                  cursorColor: Colors.transparent,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    filled: false,
                    counterText: '',
                  ),
                  onChanged: onChanged,
                  onSubmitted: (_) => onSubmitted?.call(),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Box extends StatelessWidget {
  const _Box({required this.digit, required this.active, required this.error});
  final String? digit;
  final bool active;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final border = error
        ? AppColors.error
        : active
        ? AppColors.warmGold
        : AppColors.gold.withValues(alpha: .55);
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.espresso.withValues(alpha: .72),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border, width: active ? 2 : 1.2),
      ),
      child: Text(
        digit ?? '',
        style: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppColors.text,
        ),
      ),
    );
  }
}
