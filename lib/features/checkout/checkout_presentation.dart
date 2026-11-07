import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/location/delivery_location.dart';
import '../../core/location/location_controller.dart';
import '../../core/theme/app_colors.dart';

abstract final class CheckoutStyle {
  static const cream = Color(0xFFFFF6E8);
  static const ink = Color(0xFF071325);
  static const secondary = Color(0xFF706454);
  static const edge = Color(0xFFE4D5C1);
  static const gold = Color(0xFFE7B54A);
}

class CheckoutCreamPanel extends StatelessWidget {
  const CheckoutCreamPanel({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      gradient: const LinearGradient(
        colors: [Color(0xFFFFFAF2), CheckoutStyle.cream],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      border: Border.all(color: const Color(0xFFEDD4A0)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x30000000),
          blurRadius: 18,
          offset: Offset(0, 7),
        ),
      ],
    ),
    child: DefaultTextStyle.merge(
      style: const TextStyle(
        color: CheckoutStyle.ink,
        fontSize: 16,
        height: 1.35,
      ),
      child: child,
    ),
  );
}

class CheckoutAddressMap extends StatefulWidget {
  const CheckoutAddressMap({
    super.key,
    required this.controller,
    required this.onUseCurrent,
    required this.busy,
    this.message,
    this.isError = false,
  });
  final LocationController controller;
  final VoidCallback onUseCurrent;
  final bool busy;
  final String? message;
  final bool isError;

  @override
  State<CheckoutAddressMap> createState() => _CheckoutAddressMapState();
}

class _CheckoutAddressMapState extends State<CheckoutAddressMap> {
  Future<Uint8List>? _map;
  DeliveryLocation? _shownLocation;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_refresh);
    _refresh();
  }

  @override
  void didUpdateWidget(covariant CheckoutAddressMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_refresh);
      widget.controller.addListener(_refresh);
    }
    _refresh();
  }

  void _refresh() {
    final location = widget.controller.current;
    if (location == _shownLocation) return;
    setState(() {
      _shownLocation = location;
      _map = location == null
          ? null
          : widget.controller.ola.staticMap(location);
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_refresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final location = _shownLocation;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Column(
        children: [
          SizedBox(
            height: location == null ? 140 : 164,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: const Color(0xFFECEDE5),
                  child: _map == null
                      ? const _MapPlaceholder(text: 'Choose your delivery area')
                      : FutureBuilder<Uint8List>(
                          future: _map,
                          builder: (context, snapshot) {
                            if (snapshot.hasData) {
                              return Image.memory(
                                snapshot.data!,
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
                                excludeFromSemantics: true,
                              );
                            }
                            return _MapPlaceholder(
                              text: snapshot.hasError
                                  ? 'Map unavailable · you can still enter your address'
                                  : 'Loading your delivery area…',
                            );
                          },
                        ),
                ),
                if (location != null)
                  Center(
                    child: Semantics(
                      label: location.source == LocationSource.gps
                          ? 'Current location'
                          : 'Approximate delivery area',
                      child: Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          color: const Color(0x330977FF),
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0x330977FF)),
                        ),
                        alignment: Alignment.center,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: const Color(0xFF087AFF),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: FilledButton.icon(
                    key: const ValueKey('address-use-current-location'),
                    onPressed: widget.busy ? null : widget.onUseCurrent,
                    style: FilledButton.styleFrom(
                      backgroundColor: CheckoutStyle.ink,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(48, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    icon: widget.busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location_outlined, size: 19),
                    label: Text(
                      widget.busy ? 'Finding…' : 'Use current location',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
                const Positioned(
                  bottom: 4,
                  right: 6,
                  child: Text(
                    '© Ola Maps',
                    style: TextStyle(
                      fontSize: 10,
                      color: CheckoutStyle.secondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            color: widget.isError
                ? const Color(0xFFFFEBD0)
                : const Color(0xFFE5F7E6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  widget.isError ? Icons.info_outline : Icons.check_circle,
                  color: const Color(0xFF008D38),
                  size: 30,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        location == null
                            ? 'Find your delivery area'
                            : location.source == LocationSource.pin
                            ? 'Delivery area found'
                            : 'Location found',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF103B27),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        widget.message ??
                            (location?.label ??
                                'Use your location or enter a PIN below.'),
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF40546B),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MapPlaceholder extends StatelessWidget {
  const _MapPlaceholder({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 65, 20, 14),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13, color: CheckoutStyle.secondary),
      ),
    ),
  );
}

class CheckoutTrustBenefits extends StatelessWidget {
  const CheckoutTrustBenefits({super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const items = [
        (Icons.verified_user_outlined, 'Premium quality products'),
        (Icons.lock_outline, 'Secure checkout'),
        (Icons.local_shipping_outlined, 'Safe delivery'),
        (Icons.support_agent_outlined, 'Care support'),
      ];
      final width = MediaQuery.textScalerOf(context).scale(14) > 20
          ? constraints.maxWidth
          : (constraints.maxWidth - 12) / 2;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final item in items)
            SizedBox(
              width: width,
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.gold),
                    ),
                    child: Icon(item.$1, size: 18, color: AppColors.gold),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.$2,
                      style: const TextStyle(
                        color: AppColors.cream,
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}
