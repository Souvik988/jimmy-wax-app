import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/data/catalog.dart';
import 'package:jimmy_wax_app/core/data/preview_store_repository.dart';
import 'package:jimmy_wax_app/core/money/money.dart';

void main() {
  const customerAddress = {
    'name': 'Order Test Customer',
    'phone': '9800000001',
    'address': '12 Test Street',
    'city': 'Kolkata',
    'state': 'West Bengal',
    'pin': '700001',
  };

  test(
    'preview order keeps the submitted address as an immutable snapshot',
    () async {
      final repository = PreviewStoreRepository(signedIn: true);
      final draft = {...customerAddress};
      final saved = await repository.saveAddress(draft);
      draft['name'] = 'Edited draft';
      saved['name'] = 'Edited return value';

      final order = await repository.placeOrder(
        addressId: saved['id']!,
        paymentMethod: 'Cash on Delivery',
        cart: [sampleProducts.first],
        catalog: sampleProducts,
      );
      expect(order.deliveryAddress, {...customerAddress, 'id': saved['id']});

      await repository.saveAddress({...saved, 'name': 'New recipient'});
      expect(order.deliveryAddress['name'], 'Order Test Customer');
      expect(
        () => order.deliveryAddress['name'] = 'Changed order',
        throwsUnsupportedError,
      );
    },
  );

  test(
    'preview total follows checkout shipping and COD settings on both sides of the threshold',
    () async {
      final repository = PreviewStoreRepository(signedIn: true);
      final settings = await repository.fetchSettings();
      final saved = await repository.saveAddress(customerAddress);
      final carts = [
        [sampleProducts.first],
        [
          sampleProducts[2],
          sampleProducts[2],
          sampleProducts[1],
          sampleProducts[1],
        ],
      ];
      final expectedShipping = [const Money(4000), const Money.zero()];
      for (var index = 0; index < carts.length; index++) {
        final cart = carts[index];
        final subtotal = Money.sum(cart.map((product) => product.price));
        expect(settings.shippingFor(subtotal), expectedShipping[index]);
        final order = await repository.placeOrder(
          addressId: saved['id']!,
          paymentMethod: 'Cash on Delivery',
          cart: cart,
          catalog: sampleProducts,
        );
        expect(
          order.payable,
          subtotal +
              settings.shippingFor(subtotal) +
              settings.codFeeFor(order.paymentMethod),
        );
        expect(order.items, cart);
      }
    },
  );

  test(
    'preview orders have distinct IDs and reload retains the latest order and saved addresses',
    () async {
      final repository = PreviewStoreRepository(signedIn: true);
      final saved = await repository.saveAddress(customerAddress);
      final first = await repository.placeOrder(
        addressId: saved['id']!,
        paymentMethod: 'Cash on Delivery',
        cart: [sampleProducts.first],
        catalog: sampleProducts,
      );
      final second = await repository.placeOrder(
        addressId: saved['id']!,
        paymentMethod: 'Cash on Delivery',
        cart: [sampleProducts[1]],
        catalog: sampleProducts,
      );
      expect(first.id, isNot(second.id));
      final snapshot = await repository.loadUserData(sampleProducts);
      expect(snapshot.latestOrder, same(second));
      expect(snapshot.addresses.single, saved);
      await repository.deleteAddress(saved['id']!);
      expect(
        (await repository.loadUserData(sampleProducts)).addresses,
        isEmpty,
      );
      expect(second.deliveryAddress['name'], 'Order Test Customer');
    },
  );

  test(
    'preview refuses an order for an address that has not been saved',
    () async {
      final repository = PreviewStoreRepository(signedIn: true);
      await expectLater(
        repository.placeOrder(
          addressId: 'missing-address',
          paymentMethod: 'Cash on Delivery',
          cart: [sampleProducts.first],
          catalog: sampleProducts,
        ),
        throwsFormatException,
      );
    },
  );
}
