import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow_shop/providers/cart_provider.dart';
import 'package:taskflow_shop/screens/checkout_screen.dart';
import 'package:taskflow_shop/screens/order_confirmation_screen.dart';

import 'support/fakes.dart';

Future<ProviderContainer> pumpCheckout(
  WidgetTester tester, {
  required bool withItem,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(600, 1600);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final container = ProviderContainer();
  addTearDown(container.dispose);
  if (withItem) {
    container.read(cartProvider.notifier).add(makeProduct(id: 'a'));
  }

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: CheckoutScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> tapPlaceOrder(WidgetTester tester) async {
  final button = find.widgetWithText(ElevatedButton, 'Place order');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pump(); // placeOrder() finishes
  await tester.pump(const Duration(milliseconds: 300)); // snackbar animation
}

void main() {
  testWidgets('empty cart: a hint is shown and Place order is disabled',
      (tester) async {
    await pumpCheckout(tester, withItem: false);

    expect(
      find.text('Your cart is empty. Add a product before you place an order.'),
      findsOneWidget,
    );
    final button = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Place order'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('invalid address: errors are shown and nothing is placed',
      (tester) async {
    final container = await pumpCheckout(tester, withItem: true);

    await tapPlaceOrder(tester);

    expect(find.text('Enter your full name'), findsOneWidget);
    expect(find.text('Enter your street address'), findsOneWidget);
    expect(find.text('Enter your city'), findsOneWidget);
    expect(find.text('Enter a valid postal code'), findsOneWidget);
    expect(find.text('Please fix the highlighted address fields.'),
        findsOneWidget);
    expect(find.byType(OrderConfirmationScreen), findsNothing);
    expect(container.read(cartProvider), isNotEmpty); // cart untouched
  });

  testWidgets('a partly filled address only flags the missing fields',
      (tester) async {
    await pumpCheckout(tester, withItem: true);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Full name'), 'Ayesha Khan');
    await tapPlaceOrder(tester);

    expect(find.text('Enter your full name'), findsNothing);
    expect(find.text('Enter your street address'), findsOneWidget);
    expect(find.text('Enter your city'), findsOneWidget);
    expect(find.text('Enter a valid postal code'), findsOneWidget);
  });
}
