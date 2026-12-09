import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow_shop/models/product.dart';
import 'package:taskflow_shop/providers/cart_provider.dart';
import 'package:taskflow_shop/providers/totals_provider.dart';

Product product(String id, double price, {int stock = 50}) => Product(
      id: id,
      name: 'Product $id',
      category: 'Test',
      price: price,
      stock: stock,
      imageUrl: 'https://example.test/$id.png',
    );

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
  });

  void addUnits(Product p, int count) {
    for (var i = 0; i < count; i++) {
      container.read(cartProvider.notifier).add(p);
    }
  }

  final a = product('a', 19.99);
  final b = product('b', 9.99);

  test('empty cart has zero subtotal, tax and shipping', () {
    final totals = container.read(totalsProvider);
    expect(totals.subtotalCents, 0);
    expect(totals.taxCents, 0);
    expect(totals.shippingCents, 0);
    expect(totals.totalCents, 0);
  });

  test('sample cart below the free-shipping threshold pays shipping', () {
    addUnits(a, 2); // 2 x 19.99 = 39.98
    addUnits(b, 1); // 1 x  9.99 =  9.99

    final totals = container.read(totalsProvider);
    expect(totals.subtotalCents, 4997); // $49.97
    expect(totals.taxCents, 400); // 8% of 49.97 = 3.9976 -> $4.00
    expect(totals.shippingCents, 599); // $5.99
    expect(totals.totalCents, 5996); // $59.96
  });

  test('sample cart above the threshold ships free', () {
    addUnits(a, 2);
    addUnits(b, 2); // subtotal 39.98 + 19.98 = 59.96

    final totals = container.read(totalsProvider);
    expect(totals.subtotalCents, 5996);
    expect(totals.taxCents, 480); // 8% of 59.96 = 4.7968 -> $4.80
    expect(totals.shippingCents, 0);
    expect(totals.totalCents, 6476);
  });

  test('a subtotal of exactly \$50.00 ships free', () {
    addUnits(product('c', 25.00), 2);

    final totals = container.read(totalsProvider);
    expect(totals.subtotalCents, 5000);
    expect(totals.shippingCents, 0);
    expect(totals.taxCents, 400);
    expect(totals.totalCents, 5400);
  });

  test('totals update when the quantity changes', () {
    addUnits(a, 1);
    expect(container.read(totalsProvider).subtotalCents, 1999);
    expect(container.read(totalsProvider).shippingCents, 599);

    container.read(cartProvider.notifier).setQuantity('a', 3);
    expect(container.read(totalsProvider).subtotalCents, 5997);
    expect(container.read(totalsProvider).shippingCents, 0);
  });

  test('totals update when a line is removed', () {
    addUnits(a, 1);
    addUnits(b, 1);
    container.read(cartProvider.notifier).remove('a');

    expect(container.read(totalsProvider).subtotalCents, 999);
  });
}
