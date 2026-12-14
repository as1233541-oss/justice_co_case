import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:taskflow_shop/data/order_sync_api.dart';
import 'package:taskflow_shop/models/product.dart';
import 'package:taskflow_shop/providers/cart_provider.dart';
import 'package:taskflow_shop/providers/checkout_form_provider.dart';
import 'package:taskflow_shop/providers/network_provider.dart';
import 'package:taskflow_shop/providers/order_history_provider.dart';
import 'package:taskflow_shop/providers/order_provider.dart';
import 'package:taskflow_shop/providers/sync_provider.dart';

class FakeNetworkStatus implements NetworkStatus {
  bool online;
  final _controller = StreamController<bool>.broadcast();

  FakeNetworkStatus({this.online = true});

  @override
  Future<bool> get isOnline async => online;

  @override
  Stream<bool> get onChanged => _controller.stream;

  void setOnline(bool value) {
    online = value;
    _controller.add(value);
  }
}

const product = Product(
  id: 'a',
  name: 'Product a',
  category: 'Test',
  price: 20.00,
  stock: 10,
  imageUrl: 'https://example.test/a.png',
);

void main() {
  late Directory tempDir;
  late Box<String> ordersBox;
  late FakeNetworkStatus network;
  late FakeOrderSyncApi api;
  late bool serverUp;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('hive_orders_test');
    Hive.init(tempDir.path);
    ordersBox = await Hive.openBox<String>('orders');
    network = FakeNetworkStatus();
    serverUp = true;
    api = FakeOrderSyncApi(latency: Duration.zero, isServerUp: () => serverUp);
  });

  tearDown(() async {
    // Let any fire-and-forget sync finish before the box is closed.
    await Future<void>.delayed(const Duration(milliseconds: 30));
    await Hive.close();
    tempDir.deleteSync(recursive: true);
  });

  ProviderContainer makeContainer() {
    final container = ProviderContainer(overrides: [
      ordersBoxProvider.overrideWithValue(ordersBox),
      networkStatusProvider.overrideWithValue(network),
      orderSyncApiProvider.overrideWithValue(api),
    ]);
    addTearDown(container.dispose);
    return container;
  }

  void fillValidForm(ProviderContainer c) {
    final form = c.read(checkoutFormProvider.notifier);
    form.setFullName('Ayesha Khan');
    form.setAddress('12 Garden Road');
    form.setCity('Multan');
    form.setPostalCode('60000');
  }

  void addToCart(ProviderContainer c) {
    c.read(cartProvider.notifier).add(product);
    c.read(cartProvider.notifier).add(product);
  }

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 50));

  group('saving orders', () {
    test('a confirmed order is saved locally as unsynced and the cart is cleared',
        () async {
      network.online = false;
      final c = makeContainer();
      addToCart(c);
      fillValidForm(c);

      final result = await c.read(lastOrderProvider.notifier).placeOrder();

      expect(result.confirmation, isNotNull);
      expect(ordersBox.length, 1);
      expect(c.read(orderHistoryProvider).single.synced, isFalse);
      expect(c.read(cartProvider), isEmpty);
    });

    test('saved orders are still there after a restart', () async {
      network.online = false;
      final first = makeContainer();
      addToCart(first);
      fillValidForm(first);
      await first.read(lastOrderProvider.notifier).placeOrder();

      final restarted = makeContainer(); // new container, same Hive box
      final orders = restarted.read(orderHistoryProvider);
      expect(orders.length, 1);
      expect(orders.single.synced, isFalse);
      expect(orders.single.lines.single.quantity, 2);
    });
  });

  group('bad input', () {
    test('an empty cart is rejected and nothing is saved', () async {
      final c = makeContainer();
      fillValidForm(c);

      final result = await c.read(lastOrderProvider.notifier).placeOrder();

      expect(result.error, PlaceOrderError.emptyCart);
      expect(ordersBox.isEmpty, isTrue);
    });

    test('an invalid address is rejected, the cart is kept and errors are shown',
        () async {
      final c = makeContainer();
      addToCart(c);

      final result = await c.read(lastOrderProvider.notifier).placeOrder();

      expect(result.error, PlaceOrderError.invalidAddress);
      expect(c.read(cartProvider), isNotEmpty);
      expect(c.read(checkoutFormProvider).showErrors, isTrue);
      expect(ordersBox.isEmpty, isTrue);
    });

    test('a double submit saves only one order', () async {
      network.online = false;
      final c = makeContainer();
      addToCart(c);
      fillValidForm(c);
      final notifier = c.read(lastOrderProvider.notifier);

      final first = notifier.placeOrder();
      final second = notifier.placeOrder(); // tapped again while saving
      final results = await Future.wait([first, second]);

      expect(results.where((r) => r.confirmation != null).length, 1);
      expect(
        results.where((r) => r.error == PlaceOrderError.alreadyPlacing).length,
        1,
      );
      expect(ordersBox.length, 1);
    });
  });

  group('sync queue', () {
    test('an order made while offline stays pending', () async {
      network.online = false;
      final c = makeContainer();
      addToCart(c);
      fillValidForm(c);

      await c.read(lastOrderProvider.notifier).placeOrder();
      await settle();

      expect(c.read(pendingOrdersCountProvider), 1);
      expect(api.received, isEmpty);
    });

    test('an order made while online is synced', () async {
      final c = makeContainer();
      addToCart(c);
      fillValidForm(c);

      final result = await c.read(lastOrderProvider.notifier).placeOrder();
      await settle();

      expect(c.read(pendingOrdersCountProvider), 0);
      expect(c.read(orderHistoryProvider).single.synced, isTrue);
      expect(api.received, contains(result.confirmation!.orderId));
    });

    test('coming back online syncs the queued order', () async {
      network.online = false;
      final c = makeContainer();
      addToCart(c);
      fillValidForm(c);
      await c.read(lastOrderProvider.notifier).placeOrder();
      await settle();
      expect(c.read(pendingOrdersCountProvider), 1);

      network.setOnline(true);
      await settle();

      expect(c.read(pendingOrdersCountProvider), 0);
    });

    test('a server that is down leaves the order pending until it recovers',
        () async {
      serverUp = false;
      final c = makeContainer();
      addToCart(c);
      fillValidForm(c);
      await c.read(lastOrderProvider.notifier).placeOrder();
      await settle();
      expect(c.read(pendingOrdersCountProvider), 1);

      serverUp = true;
      final result = await c.read(syncProvider.notifier).syncPending();

      expect(result.synced, 1);
      expect(c.read(pendingOrdersCountProvider), 0);
    });
  });
}
