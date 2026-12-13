import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow_shop/providers/order_history_provider.dart';
import 'package:taskflow_shop/screens/catalogue_screen.dart';
import 'package:taskflow_shop/widgets/product_card.dart';

import 'support/fakes.dart';

Future<void> pumpCatalogue(
  WidgetTester tester, {
  required double width,
  double height = 1000,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = Size(width, height);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      // The app bar shows a pending-orders badge; give it a fixed value so
      // these tests do not need the orders database.
      overrides: [pendingOrdersCountProvider.overrideWithValue(0)],
      child: MaterialApp(
        home: CatalogueScreen(
          repository: FakeProductRepository(sampleProducts(24)),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// How many product cards sit on the first row of the grid.
int cardsInFirstRow(WidgetTester tester) {
  final cards = find.byType(ProductCard);
  final firstTop = tester.getTopLeft(cards.first).dy;
  var count = 0;
  for (var i = 0; i < cards.evaluate().length; i++) {
    if ((tester.getTopLeft(cards.at(i)).dy - firstTop).abs() < 1) count++;
  }
  return count;
}

void main() {
  group('catalogue grid columns', () {
    testWidgets('phone width (360 dp) shows 2 columns', (tester) async {
      await pumpCatalogue(tester, width: 360);
      expect(cardsInFirstRow(tester), 2);
      expect(tester.takeException(), isNull); // no overflow
    });

    testWidgets('tablet width (800 dp) shows 4 columns', (tester) async {
      await pumpCatalogue(tester, width: 800);
      expect(cardsInFirstRow(tester), 4);
      expect(tester.takeException(), isNull);
    });

    testWidgets('wide tablet (1100 dp) shows 5 columns', (tester) async {
      await pumpCatalogue(tester, width: 1100);
      expect(cardsInFirstRow(tester), 5);
      expect(tester.takeException(), isNull);
    });

    testWidgets('large system text does not overflow the cards on a phone',
        (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await pumpCatalogue(tester, width: 360);

      expect(find.byType(ProductCard), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });

  group('catalogue filters', () {
    testWidgets('search narrows the list', (tester) async {
      await pumpCatalogue(tester, width: 800);
      expect(find.text('24 products'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Product 24');
      await tester.pumpAndSettle();

      expect(find.text('1 product'), findsOneWidget);
      expect(find.byType(ProductCard), findsOneWidget);
    });

    testWidgets('a category chip filters the list', (tester) async {
      await pumpCatalogue(tester, width: 800);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Focus'));
      await tester.pumpAndSettle();

      expect(find.text('8 products'), findsOneWidget); // i % 3 == 1 -> 8 of 24
    });
  });
}
