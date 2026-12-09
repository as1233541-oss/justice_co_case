// Checkout form values and their validation. No card details are collected:
// the payment method is only a choice, and the order is a simulation.
enum PaymentMethod {
  card('Credit/debit card'),
  paypal('PayPal'),
  cashOnDelivery('Cash on delivery');

  final String label;
  const PaymentMethod(this.label);
}

class CheckoutFormState {
  final String fullName;
  final String address;
  final String city;
  final String postalCode;
  final PaymentMethod paymentMethod;
  final bool showErrors; // errors are shown only after a failed submit

  const CheckoutFormState({
    this.fullName = '',
    this.address = '',
    this.city = '',
    this.postalCode = '',
    this.paymentMethod = PaymentMethod.card,
    this.showErrors = false,
  });

  CheckoutFormState copyWith({
    String? fullName,
    String? address,
    String? city,
    String? postalCode,
    PaymentMethod? paymentMethod,
    bool? showErrors,
  }) =>
      CheckoutFormState(
        fullName: fullName ?? this.fullName,
        address: address ?? this.address,
        city: city ?? this.city,
        postalCode: postalCode ?? this.postalCode,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        showErrors: showErrors ?? this.showErrors,
      );

  String? get fullNameError =>
      fullName.trim().length < 2 ? 'Enter your full name' : null;
  String? get addressError =>
      address.trim().isEmpty ? 'Enter your street address' : null;
  String? get cityError => city.trim().isEmpty ? 'Enter your city' : null;
  String? get postalCodeError =>
      postalCode.trim().length < 3 ? 'Enter a valid postal code' : null;

  bool get isValid =>
      fullNameError == null &&
      addressError == null &&
      cityError == null &&
      postalCodeError == null;
}
