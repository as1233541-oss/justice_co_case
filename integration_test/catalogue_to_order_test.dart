// Integration test: catalogue -> product detail -> cart -> checkout ->
// confirmed order -> order history. It runs the real app screens and the real
// Hive storage (in a temporary folder). Only the product list and the network
// status are faked, so no internet is needed.
//
// Run on a connected device or emulator:
//   flutter test integration_test/catalogue_to_order_test.dart -d <device id>
// or record the result into the README:
//   dart tool/run_integration_test.dart <device id>
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:integration_test/integration_test.dart';
import 'package:taskflow_shop/main.dart' show TaskFlowApp;
import 'package:taskflow_shop/providers/network_provider.dart';
import 'package:taskflow_shop/providers/order_history_provider.dart';
import 'package:taskflow_shop/screens/catalogue_screen.dart';
import 'package:taskflow_shop/widgets/product_card.dart';

import '../test/support/fakes.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('catalogue to cart to confirmed order', (tester) async {
    final dir = Directory.systemTemp.createTempSync('taskflow_it');
    Hive.init(dir.path);
    final ordersBox = await Hive.openBox<String>('orders');
    addTearDown(() async {
      await Hive.close();
      dir.deleteSync(recursive: true);
    });

    final products = [
      makeProduct(id: 'p1', name: 'Sprint Board', price: 20.00),
      makeProduct(id: 'p2', name: 'Focus Timer', price: 9.99),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ordersBoxProvider.overrideWithValue(ordersBox),
          // Offline, so the new order stays in the sync queue (pending badge).
          networkStatusProvider
              .overrideWithValue(FakeNetworkStatus(online: false)),
        ],
        child: TaskFlowApp(
          home: CatalogueScreen(repository: FakeProductRepository(products)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Catalogue: open the first product.
    expect(find.text('Sprint Board'), findsOneWidget);
    await tester.tap(find.byType(ProductCard).first);
    await tester.pumpAndSettle();

    // 2. Detail: add it to the cart, then go back.
    expect(find.text('Product details'), findsOneWidget);
    await tester.tap(find.text('Add to cart'));
    await tester.pumpAndSettle();
    expect(find.textContaining('added to cart'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // 3. Cart: raise the quantity to 2 and check the totals.
    await tester.tap(find.byTooltip('Cart'));
    await tester.pumpAndSettle();
    expect(find.text('Your cart'), findsOneWidget);
    await tester.tap(find.byTooltip('Increase quantity'));
    await tester.pumpAndSettle();
    // 2 x 20.00 = 40.00, tax 3.20, shipping 5.99
    expect(find.text('\$49.19'), findsOneWidget);

    // 4. Checkout: fill the address and place the order.
    await tester.tap(find.text('Checkout'));
    await tester.pumpAndSettle();
    Future<void> fill(String label, String value) async {
      final field = find.widgetWithText(TextFormField, label);
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
    }

    await fill('Full name', 'Ayesha Khan');
    await fill('Street address', '12 Garden Road');
    await fill('City', 'Multan');
    await fill('Postal code', '60000');
    final placeOrder = find.widgetWithText(ElevatedButton, 'Place order');
    await tester.ensureVisible(placeOrder);
    await tester.tap(placeOrder);
    await tester.pumpAndSettle();

    // 5. Confirmation.
    expect(find.text('Order placed'), findsOneWidget);
    expect(find.textContaining('\$49.19'), findsOneWidget);

    // 6. The order is saved locally and waits for sync while offline.
    await tester.tap(find.text('View order history'));
    await tester.pumpAndSettle();
    expect(find.text('Pending sync'), findsOneWidget);
    expect(find.textContaining('You are offline'), findsOneWidget);
    expect(ordersBox.length, 1);
  });
}
