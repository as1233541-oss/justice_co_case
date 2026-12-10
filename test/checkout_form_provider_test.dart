import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow_shop/models/checkout_form.dart';
import 'package:taskflow_shop/providers/checkout_form_provider.dart';

void main() {
  late ProviderContainer container;
  late CheckoutFormNotifier form;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
    form = container.read(checkoutFormProvider.notifier);
  });

  test('an empty form is invalid and shows errors after a submit attempt', () {
    expect(container.read(checkoutFormProvider).showErrors, isFalse);

    expect(form.validate(), isFalse);

    final state = container.read(checkoutFormProvider);
    expect(state.showErrors, isTrue);
    expect(state.fullNameError, isNotNull);
    expect(state.postalCodeError, isNotNull);
  });

  test('a filled form is valid', () {
    form.setFullName('Ayesha Khan');
    form.setAddress('12 Garden Road');
    form.setCity('Multan');
    form.setPostalCode('60000');
    expect(form.validate(), isTrue);
  });

  test('values stay in the provider after the screen is gone', () {
    form.setFullName('Ayesha Khan');
    form.setPaymentMethod(PaymentMethod.paypal);

    final state = container.read(checkoutFormProvider);
    expect(state.fullName, 'Ayesha Khan');
    expect(state.paymentMethod, PaymentMethod.paypal);
  });
}
