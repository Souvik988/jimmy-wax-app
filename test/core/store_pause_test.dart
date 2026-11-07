import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/data/store_repository.dart';

void main() {
  test(
    'operator pause closes checkout even if payment/config flags are open',
    () {
      const paused = StoreSettings(
        shippingFeePaise: 0,
        freeShippingThresholdPaise: null,
        codEnabled: true,
        codMaxOrderPaise: null,
        checkoutEnabled: true,
        checkoutPolicyConfirmed: true,
        deliveryEstimate: '3–5 business days',
        ordersPaused: true,
      );
      const open = StoreSettings(
        shippingFeePaise: 0,
        freeShippingThresholdPaise: null,
        codEnabled: true,
        codMaxOrderPaise: null,
        checkoutEnabled: true,
        checkoutPolicyConfirmed: true,
        deliveryEstimate: '3–5 business days',
      );
      expect(paused.canCheckout, isFalse);
      expect(open.canCheckout, isTrue);
    },
  );
}
