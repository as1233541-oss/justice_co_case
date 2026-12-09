// Checkout form state. It lives in a provider, not in the screen, so the
// values survive when the user navigates back and returns.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/checkout_form.dart';

class CheckoutFormNotifier extends Notifier<CheckoutFormState> {
  @override
  CheckoutFormState build() => const CheckoutFormState();

  void setFullName(String value) => state = state.copyWith(fullName: value);
  void setAddress(String value) => state = state.copyWith(address: value);
  void setCity(String value) => state = state.copyWith(city: value);
  void setPostalCode(String value) => state = state.copyWith(postalCode: value);
  void setPaymentMethod(PaymentMethod value) =>
      state = state.copyWith(paymentMethod: value);

  /// Turns error messages on and returns whether the form is valid.
  bool validate() {
    state = state.copyWith(showErrors: true);
    return state.isValid;
  }

  void reset() => state = const CheckoutFormState();
}

final checkoutFormProvider =
    NotifierProvider<CheckoutFormNotifier, CheckoutFormState>(
  CheckoutFormNotifier.new,
);
