import 'package:flutter/material.dart';
import 'package:jimmy_wax_app/core/theme/app_colors.dart';
import 'package:jimmy_wax_app/core/theme/app_spacing.dart';
import 'package:jimmy_wax_app/core/theme/app_surface.dart';
import 'package:jimmy_wax_app/core/theme/app_theme.dart';
import 'package:jimmy_wax_app/core/ui/gold_button.dart';
import 'package:jimmy_wax_app/features/checkout/order_submission_overlay.dart';

/// Separate native QA entry point. Production code never imports this file.
///
/// Build only with `--target=tool/native_order_motion_audit.dart` when capturing
/// the pending overlay. This harness makes no repository or payment calls and
/// intentionally holds a QA state rather than delaying a production request.
void main() => runApp(
  MaterialApp(
    title: 'Jimmy Wax native order motion QA',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    home: const _NativeOrderMotionAudit(),
  ),
);

class _NativeOrderMotionAudit extends StatefulWidget {
  const _NativeOrderMotionAudit();

  @override
  State<_NativeOrderMotionAudit> createState() =>
      _NativeOrderMotionAuditState();
}

class _NativeOrderMotionAuditState extends State<_NativeOrderMotionAudit> {
  bool _submitting = true;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.espresso,
    appBar: AppBar(title: const Text('QA preview · order motion')),
    body: OrderSubmissionOverlay(
      submitting: _submitting,
      child: Scaffold(
        backgroundColor: AppColors.espresso,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Text(
                'Review your order',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.lg),
              _reviewCard(
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Delivery address'),
                    SizedBox(height: AppSpacing.sm),
                    Text('QA customer\n12 Test Street\nKolkata · 700001'),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _reviewCard(
                child: const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.payments_outlined,
                    color: AppColors.champagne,
                  ),
                  title: Text('Cash on Delivery'),
                  subtitle: Text('QA preview only'),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _reviewCard(
                child: const Text('1 care product · sample total ₹299'),
              ),
              const SizedBox(height: AppSpacing.xl),
              GoldButton(
                expand: true,
                label: 'Show pending preview',
                onTap: () => setState(() => _submitting = true),
              ),
            ],
          ),
        ),
      ),
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'QA only · no order is sent',
              style: TextStyle(color: AppColors.muted, fontSize: 14),
            ),
            const SizedBox(height: AppSpacing.xs),
            GoldButton(
              expand: true,
              label: _submitting
                  ? 'Complete QA request'
                  : 'Show pending request',
              onTap: () => setState(() => _submitting = !_submitting),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _reviewCard({required Widget child}) => DecoratedBox(
    decoration: AppSurface.decoration(),
    child: Padding(padding: const EdgeInsets.all(AppSpacing.md), child: child),
  );
}
