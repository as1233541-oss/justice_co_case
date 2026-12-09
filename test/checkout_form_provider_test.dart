import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow_shop/models/checkout_form.dart';
import 'package:taskflow_shop/models/product.dart';
import 'package:taskflow_shop/providers/cart_provider.dart';
import 'package:taskflow_shop/providers/checkout_form_provider.dart';
import 'package:taskflow_shop/providers/order_provider.dart';

void main() {
  late ProviderContainer container;
  late CheckoutFormNotifier form;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
    form = container.read(checkoutFormProvider.notifier);
  });

  void fillValidForm() {
    form.setFullName('Ayesha Khan');
    form.setAddress('12 Garden Road');
    form.setCity('Multan');
    form.setPostalCode('60000');
  }

  test('an empty form is invalid and shows errors after a submit attempt', () {
    expect(container.read(checkoutFormProvider).showErrors, isFalse);

    expect(form.validate(), isFalse);

    final state = container.read(checkoutFormProvider);
    expect(state.showErrors, isTrue);
    expect(state.fullNameError, isNotNull);
    expect(state.postalCodeError, isNotNull);
  });

  test('a filled form is valid', () {
    fillValidForm();
    expect(form.validate(), isTrue);
  });

  test('values stay in the provider after the screen is gone', () {
    form.setFullName('Ayesha Khan');
    form.setPaymentMethod(PaymentMethod.paypal);

    // A new read (like re-opening the screen) still sees the same values.
    final state = container.read(checkoutFormProvider);
    expect(state.fullName, 'Ayesha Khan');
    expect(state.paymentMethod, PaymentMethod.paypal);
  });

  test('placing an order empties the cart, resets the form, returns a confirmation', () {
    const product = Product(
      id: 'a',
      name: 'Product a',
      category: 'Test',
      price: 20.00,
      stock: 10,
      imageUrl: 'https://example.test/a.png',
    );
    container.read(cartProvider.notifier).add(product);
    container.read(cartProvider.notifier).add(product);
    fillValidForm();

    final order = container.read(lastOrderProvider.notifier).placeOrder();

    expect(order, isNotNull);
    expect(order!.itemCount, 2);
    expect(order.totalCents, 4000 + 320 + 599); // subtotal + 8% tax + shipping
    expect(container.read(cartProvider), isEmpty);
    expect(container.read(checkoutFormProvider).fullName, isEmpty);
  });

  test('placing an order with an empty cart does nothing', () {
    expect(container.read(lastOrderProvider.notifier).placeOrder(), isNull);
  });
}
