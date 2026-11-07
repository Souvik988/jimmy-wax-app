import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/location/delivery_location.dart';
import '../../core/location/location_controller.dart';
import '../../core/location/location_provider.dart';
import '../../core/location/ola_maps_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/ui/gold_button.dart';

/// Opens the delivery-location pop-up. [firstRun] marks the one-time prompt as
/// seen as soon as it is shown, so dismissing it never nags again.
Future<void> showLocationSheet(
  BuildContext context,
  LocationController controller, {
  bool firstRun = false,
}) async {
  if (firstRun) unawaited(controller.markPromptSeen());
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: .72),
    builder: (_) => LocationSheet(controller: controller),
  );
}

enum _Phase { intro, locating, success, failure, search }

class LocationSheet extends StatefulWidget {
  const LocationSheet({super.key, required this.controller});
  final LocationController controller;

  @override
  State<LocationSheet> createState() => _LocationSheetState();
}

class _LocationSheetState extends State<LocationSheet> {
  _Phase phase = _Phase.intro;
  String? failureMessage;
  _Recovery recovery = _Recovery.retry;
  DeliveryLocation? resolved;
  Timer? _autoClose;

  LocationController get controller => widget.controller;

  @override
  void dispose() {
    _autoClose?.cancel();
    super.dispose();
  }

  Future<void> _useCurrent() async {
    setState(() => phase = _Phase.locating);
    try {
      final location = await controller.useCurrentLocation();
      _succeed(location);
    } on LocationFailure catch (failure) {
      _fail(failure);
    } on OlaFailure catch (failure) {
      _failOla(failure);
    } catch (_) {
      _failMessage('Something went wrong. Please try again.', _Recovery.retry);
    }
  }

  void _succeed(DeliveryLocation location) {
    if (!mounted) return;
    HapticFeedback.lightImpact();
    setState(() {
      resolved = location;
      phase = _Phase.success;
    });
    _autoClose?.cancel();
    _autoClose = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  void _fail(LocationFailure failure) {
    switch (failure.kind) {
      case LocationFailureKind.serviceDisabled:
        _failMessage(
          'Location is turned off on your phone. Turn it on, or enter your PIN instead.',
          _Recovery.locationSettings,
        );
      case LocationFailureKind.denied:
        _failMessage(
          'Location permission was declined. You can try again or enter your PIN.',
          _Recovery.retry,
        );
      case LocationFailureKind.deniedForever:
        _failMessage(
          'Location access is blocked for JIMMY WAX. Allow it in settings, or enter your PIN.',
          _Recovery.appSettings,
        );
      case LocationFailureKind.timeout:
        _failMessage(
          'We couldn’t get a location fix. Try again or enter your PIN.',
          _Recovery.retry,
        );
      case LocationFailureKind.unknown:
        _failMessage(
          'We couldn’t read your location. Try again or enter your PIN.',
          _Recovery.retry,
        );
    }
  }

  void _failOla(OlaFailure failure) {
    switch (failure.kind) {
      case OlaFailureKind.network:
        _failMessage(
          'We couldn’t reach the location service. Check your connection and try again.',
          _Recovery.retry,
        );
      case OlaFailureKind.rateLimited:
        _failMessage(
          'Too many requests just now. Please try again in a moment.',
          _Recovery.retry,
        );
      case OlaFailureKind.notFound:
        _failMessage(
          'We couldn’t match that to a delivery area. Try entering your PIN.',
          _Recovery.none,
        );
      case OlaFailureKind.notConfigured:
      case OlaFailureKind.unauthorized:
      case OlaFailureKind.unknown:
        _failMessage(
          'Location lookup isn’t available right now. You can enter your PIN at checkout.',
          _Recovery.none,
        );
    }
  }

  void _failMessage(String message, _Recovery next) {
    if (!mounted) return;
    setState(() {
      failureMessage = message;
      recovery = next;
      phase = _Phase.failure;
    });
  }

  Future<void> _runRecovery() async {
    switch (recovery) {
      case _Recovery.retry:
        await _useCurrent();
      case _Recovery.appSettings:
        await controller.provider.openAppSettings();
      case _Recovery.locationSettings:
        await controller.provider.openLocationSettings();
      case _Recovery.none:
        setState(() => phase = _Phase.search);
    }
  }

  String get _recoveryLabel => switch (recovery) {
    _Recovery.retry => 'Try again',
    _Recovery.appSettings => 'Open settings',
    _Recovery.locationSettings => 'Turn on location',
    _Recovery.none => 'Enter PIN or area',
  };

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        key: const ValueKey('location-sheet'),
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.softSurface, AppColors.night],
          ),
          border: Border(
            top: BorderSide(color: AppColors.gold.withValues(alpha: .55)),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: .4),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AnimatedSwitcher(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, .04),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: KeyedSubtree(
                    key: ValueKey(phase),
                    child: switch (phase) {
                      _Phase.intro => _intro(context),
                      _Phase.locating => _locating(context),
                      _Phase.success => _success(context),
                      _Phase.failure => _failure(context),
                      _Phase.search => _SearchPanel(
                        controller: controller,
                        onResolved: _succeed,
                        onBack: () => setState(() => phase = _Phase.intro),
                        onFailure: _failOla,
                      ),
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _intro(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        const _PinBadge(),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          header: true,
          child: Text(
            'Where should we deliver?',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(fontSize: 24),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        const Text(
          'Share your location once and we’ll show whether JIMMY WAX delivers to you. It’s only used to find your delivery area.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, height: 1.45),
        ),
        const SizedBox(height: AppSpacing.lg),
        GoldButton(
          key: const ValueKey('location-use-current'),
          pill: true,
          expand: true,
          label: 'Use my current location',
          onTap: _useCurrent,
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          key: const ValueKey('location-enter-manually'),
          onPressed: () => setState(() => phase = _Phase.search),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: const StadiumBorder(),
            foregroundColor: AppColors.champagne,
            side: BorderSide(color: AppColors.gold.withValues(alpha: .6)),
          ),
          child: const Text('Enter PIN or search area'),
        ),
        TextButton(
          key: const ValueKey('location-not-now'),
          onPressed: () => Navigator.of(context).maybePop(),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          child: const Text('Not now'),
        ),
      ],
    );
  }

  Widget _locating(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28),
    child: Semantics(
      liveRegion: true,
      label: 'Finding your delivery area',
      child: const Column(
        children: [
          SizedBox(
            width: 44,
            height: 44,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: AppColors.gold,
            ),
          ),
          SizedBox(height: AppSpacing.md),
          Text('Finding your delivery area…', style: TextStyle(fontSize: 16)),
        ],
      ),
    ),
  );

  Widget _success(BuildContext context) {
    final location = resolved!;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final serviceable = controller.serviceable;
        return Column(
          children: [
            const _CheckBadge(),
            const SizedBox(height: AppSpacing.md),
            Semantics(
              liveRegion: true,
              child: Text(
                'Delivering to ${location.label}',
                key: const ValueKey('location-success-title'),
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.headlineSmall?.copyWith(fontSize: 24),
              ),
            ),
            if (location.formattedAddress.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                location.formattedAddress,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.muted, fontSize: 14),
              ),
            ],
            if (serviceable != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Semantics(
                liveRegion: true,
                child: Text(
                  serviceable
                      ? 'Great news, we deliver to this area.'
                      : 'We don’t deliver here just yet. You can still browse everything.',
                  key: const ValueKey('location-serviceability'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: serviceable ? AppColors.champagne : AppColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            GoldButton(
              pill: true,
              expand: true,
              label: 'Start browsing',
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ],
        );
      },
    );
  }

  Widget _failure(BuildContext context) => Column(
    children: [
      const Icon(Icons.location_off_outlined, size: 44, color: AppColors.gold),
      const SizedBox(height: AppSpacing.sm),
      Semantics(
        liveRegion: true,
        child: Text(
          failureMessage ?? '',
          key: const ValueKey('location-failure'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, height: 1.45),
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      GoldButton(
        key: const ValueKey('location-recovery'),
        pill: true,
        expand: true,
        label: _recoveryLabel,
        onTap: _runRecovery,
      ),
      const SizedBox(height: 12),
      if (recovery != _Recovery.none)
        OutlinedButton(
          onPressed: () => setState(() => phase = _Phase.search),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: const StadiumBorder(),
            foregroundColor: AppColors.champagne,
            side: BorderSide(color: AppColors.gold.withValues(alpha: .6)),
          ),
          child: const Text('Enter PIN or search area'),
        ),
      TextButton(
        onPressed: () => Navigator.of(context).maybePop(),
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
        child: const Text('Not now'),
      ),
    ],
  );
}

enum _Recovery { retry, appSettings, locationSettings, none }

/// Gold map pin with two soft pulses (skipped for reduced motion).
class _PinBadge extends StatefulWidget {
  const _PinBadge();
  @override
  State<_PinBadge> createState() => _PinBadgeState();
}

class _PinBadgeState extends State<_PinBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!MediaQuery.disableAnimationsOf(context)) {
      // Two pulses, then rest: motion that guides, never loops.
      _c.forward().then((_) {
        if (mounted) _c.forward(from: 0);
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 96,
      height: 96,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) => Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 56 + 40 * _c.value,
              height: 56 + 40 * _c.value,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.gold.withValues(alpha: .22 * (1 - _c.value)),
              ),
            ),
            child!,
          ],
        ),
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [AppColors.champagne, AppColors.gold],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.gold.withValues(alpha: .35),
                blurRadius: 20,
              ),
            ],
          ),
          child: const Icon(
            Icons.location_on_rounded,
            color: AppColors.espresso,
            size: 34,
          ),
        ),
      ),
    ),
  );
}

class _CheckBadge extends StatelessWidget {
  const _CheckBadge();
  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: reduceMotion ? 1 : .6, end: 1),
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 420),
        curve: Curves.elasticOut,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [AppColors.champagne, AppColors.gold],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.gold.withValues(alpha: .4),
                blurRadius: 24,
              ),
            ],
          ),
          child: const Icon(
            Icons.check_rounded,
            color: AppColors.espresso,
            size: 40,
          ),
        ),
      ),
    );
  }
}

/// Manual entry: a 6-digit PIN, or an area searched through Ola autocomplete.
class _SearchPanel extends StatefulWidget {
  const _SearchPanel({
    required this.controller,
    required this.onResolved,
    required this.onBack,
    required this.onFailure,
  });
  final LocationController controller;
  final ValueChanged<DeliveryLocation> onResolved;
  final VoidCallback onBack;
  final ValueChanged<OlaFailure> onFailure;

  @override
  State<_SearchPanel> createState() => _SearchPanelState();
}

class _SearchPanelState extends State<_SearchPanel> {
  final field = TextEditingController();
  Timer? _debounce;
  int _request = 0;
  bool loading = false;
  bool resolving = false;
  String? error;
  List<PlaceSuggestion> results = const [];

  bool get isPin => RegExp(r'^[1-9][0-9]{5}$').hasMatch(field.text.trim());

  @override
  void dispose() {
    _debounce?.cancel();
    field.dispose();
    super.dispose();
  }

  void _changed(String value) {
    _debounce?.cancel();
    // Invalidate the previous response as soon as the text changes, including
    // while the next request is still being debounced or the field is cleared.
    _request++;
    setState(() {
      error = null;
      results = const [];
      loading = false;
    });
    if (value.trim().length < 3 || isPin) return;
    _debounce = Timer(const Duration(milliseconds: 380), () => _search(value));
  }

  Future<void> _search(String value) async {
    final id = ++_request;
    setState(() => loading = true);
    try {
      final found = await widget.controller.search(value);
      if (!mounted || id != _request) return;
      setState(() {
        results = found;
        loading = false;
      });
    } on OlaFailure catch (failure) {
      if (!mounted || id != _request) return;
      setState(() {
        loading = false;
        error = switch (failure.kind) {
          OlaFailureKind.network =>
            'Couldn’t reach the location service. Check your connection.',
          OlaFailureKind.rateLimited => 'Too many searches. Try again shortly.',
          _ => 'Search isn’t available right now. Try a 6-digit PIN.',
        };
      });
    }
  }

  Future<void> _resolve(Future<DeliveryLocation> Function() action) async {
    setState(() {
      resolving = true;
      error = null;
    });
    try {
      final location = await action();
      widget.onResolved(location);
    } on OlaFailure catch (failure) {
      if (!mounted) return;
      if (failure.kind == OlaFailureKind.notFound) {
        setState(() {
          resolving = false;
          error = 'We couldn’t find that PIN. Check it and try again.';
        });
      } else {
        setState(() => resolving = false);
        widget.onFailure(failure);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: resolving ? null : widget.onBack,
            icon: const Icon(Icons.arrow_back),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                'Enter PIN or search area',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontSize: 20),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.sm),
      TextField(
        key: const ValueKey('location-search'),
        controller: field,
        autofocus: true,
        enabled: !resolving,
        textInputAction: TextInputAction.search,
        keyboardType: TextInputType.streetAddress,
        decoration: InputDecoration(
          labelText: 'PIN code or area',
          hintText: 'PIN code or area',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: loading || resolving
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: AppColors.gold,
                    ),
                  ),
                )
              : null,
        ),
        onChanged: _changed,
      ),
      const Padding(
        padding: EdgeInsets.only(top: 8),
        child: Text(
          'Try a 6-digit PIN or an area such as Salt Lake.',
          style: TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      ),
      if (error != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Semantics(
            liveRegion: true,
            child: Text(
              error!,
              key: const ValueKey('location-search-error'),
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        ),
      const SizedBox(height: AppSpacing.xs),
      if (isPin)
        _ResultTile(
          key: const ValueKey('location-use-pin'),
          icon: Icons.pin_drop_outlined,
          title: 'Use PIN ${field.text.trim()}',
          subtitle: 'Find the delivery area for this PIN code',
          onTap: resolving
              ? null
              : () =>
                    _resolve(() => widget.controller.usePin(field.text.trim())),
        )
      else
        for (final suggestion in results)
          _ResultTile(
            icon: Icons.location_on_outlined,
            title: suggestion.title,
            subtitle: suggestion.subtitle,
            onTap: resolving
                ? null
                : () => _resolve(() => widget.controller.choose(suggestion)),
          ),
      if (!isPin &&
          !loading &&
          error == null &&
          results.isEmpty &&
          field.text.trim().length >= 3)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Text(
            'No matches yet. Try a 6-digit PIN or a nearby landmark.',
            style: TextStyle(color: AppColors.muted),
          ),
        ),
    ],
  );
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    minVerticalPadding: 10,
    leading: Icon(icon, color: AppColors.gold),
    title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
    subtitle: Text(
      subtitle,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(color: AppColors.muted, fontSize: 12),
    ),
    onTap: onTap,
  );
}
