import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow_shop/models/product.dart';
import 'package:taskflow_shop/providers/cart_provider.dart';

Product product(String id, {double price = 10, int stock = 5}) => Product(
      id: id,
      name: 'Product $id',
      category: 'Test',
      price: price,
      stock: stock,
      imageUrl: 'https://example.test/$id.png',
    );

void main() {
  late ProviderContainer container;
  late CartNotifier cart;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
    cart = container.read(cartProvider.notifier);
  });

  test('adding a product creates a line, adding again increases the quantity', () {
    final p = product('a');
    expect(cart.add(p), isTrue);
    expect(cart.add(p), isTrue);

    final items = container.read(cartProvider);
    expect(items.length, 1);
    expect(items.single.quantity, 2);
  });

  test('quantity is capped at the available stock', () {
    final p = product('a', stock: 2);
    expect(cart.add(p), isTrue);
    expect(cart.add(p), isTrue);
    expect(cart.add(p), isFalse); // third unit is refused

    expect(container.read(cartProvider).single.quantity, 2);
  });

  test('an out-of-stock product cannot be added', () {
    expect(cart.add(product('a', stock: 0)), isFalse);
    expect(container.read(cartProvider), isEmpty);
  });

  test('setting the quantity to zero removes the line', () {
    cart.add(product('a'));
    cart.setQuantity('a', 0);
    expect(container.read(cartProvider), isEmpty);
  });

  test('increment, decrement and remove change the right line', () {
    cart.add(product('a'));
    cart.add(product('b'));

    cart.increment('a');
    expect(container.read(cartProvider).first.quantity, 2);

    cart.decrement('a');
    cart.decrement('a'); // goes to 0, so the line disappears
    expect(container.read(cartProvider).map((i) => i.product.id), ['b']);

    cart.remove('b');
    expect(container.read(cartProvider), isEmpty);
  });

  test('cart count adds up the quantities of every line', () {
    cart.add(product('a'));
    cart.add(product('a'));
    cart.add(product('b'));
    expect(container.read(cartCountProvider), 3);

    cart.clear();
    expect(container.read(cartCountProvider), 0);
  });
}
