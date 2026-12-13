import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow_shop/providers/cart_provider.dart';
import 'package:taskflow_shop/screens/cart_screen.dart';

import 'support/fakes.dart';

/// Opens the cart screen on a phone-sized surface with one unit of a $19.99 product.
Future<ProviderContainer> pumpCart(WidgetTester tester, {int stock = 10}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(400, 900);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final container = ProviderContainer();
  addTearDown(container.dispose);
  container.read(cartProvider.notifier).add(
        makeProduct(id: 'a', name: 'Focus Timer', price: 19.99, stock: stock),
      );

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: CartScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

IconButton plusButton(WidgetTester tester) => tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('Increase quantity'),
        matching: find.byType(IconButton),
      ),
    );

void main() {
  testWidgets('one unit shows the expected totals', (tester) async {
    await pumpCart(tester);

    expect(find.text('Focus Timer'), findsOneWidget);
    expect(find.text('\$1.60'), findsOneWidget); // tax: 8% of 19.99
    expect(find.text('\$5.99'), findsOneWidget); // shipping, under $50
    expect(find.text('\$27.58'), findsOneWidget); // 19.99 + 1.60 + 5.99
  });

  testWidgets('increasing the quantity updates the totals instantly',
      (tester) async {
    final container = await pumpCart(tester);

    await tester.tap(find.byTooltip('Increase quantity'));
    await tester.pump();

    expect(container.read(cartProvider).single.quantity, 2);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('\$3.20'), findsOneWidget); // tax on 39.98
    expect(find.text('\$49.17'), findsOneWidget); // 39.98 + 3.20 + 5.99
    expect(find.text('\$27.58'), findsNothing);
  });

  testWidgets('decreasing to zero removes the line and shows the empty cart',
      (tester) async {
    final container = await pumpCart(tester);

    await tester.tap(find.byTooltip('Decrease quantity'));
    await tester.pump();

    expect(container.read(cartProvider), isEmpty);
    expect(find.text('Your cart is empty'), findsOneWidget);
  });

  testWidgets('Remove deletes the line', (tester) async {
    final container = await pumpCart(tester);

    await tester.tap(find.text('Remove'));
    await tester.pump();

    expect(container.read(cartProvider), isEmpty);
    expect(find.text('Focus Timer'), findsNothing);
  });

  testWidgets('the plus button is disabled once the stock limit is reached',
      (tester) async {
    final container = await pumpCart(tester, stock: 2);
    expect(plusButton(tester).onPressed, isNotNull);

    await tester.tap(find.byTooltip('Increase quantity'));
    await tester.pump();

    expect(container.read(cartProvider).single.quantity, 2);
    expect(plusButton(tester).onPressed, isNull);
  });
}
