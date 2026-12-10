// Checkout screen. Every field reads from and writes to checkoutFormProvider,
// so the values are still there if the user goes back to the cart and returns.
// "Place order" only simulates an order; no payment is taken.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/checkout_form.dart';
import '../providers/cart_provider.dart';
import '../providers/checkout_form_provider.dart';
import '../providers/order_provider.dart';
import '../providers/totals_provider.dart';
import '../widgets/totals_summary.dart';
import 'order_confirmation_screen.dart';

class CheckoutScreen extends ConsumerWidget {
  const CheckoutScreen({super.key});

  Widget _field({
    required String label,
    required String initial,
    required ValueChanged<String> onChanged,
    String? error,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      initialValue: initial,
      onChanged: onChanged,
      keyboardType: keyboardType,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: label,
        errorText: error,
        filled: true,
        fillColor: Colors.white,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Future<void> _placeOrder(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final result = await ref.read(lastOrderProvider.notifier).placeOrder();

    if (result.confirmation != null) {
      navigator.pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => const OrderConfirmationScreen(),
        ),
        (route) => route.isFirst,
      );
      return;
    }

    final message = switch (result.error) {
      PlaceOrderError.emptyCart => 'Your cart is empty.',
      PlaceOrderError.invalidAddress =>
        'Please fix the highlighted address fields.',
      PlaceOrderError.saveFailed =>
        'Could not save your order. Please try again.',
      PlaceOrderError.alreadyPlacing || null => null,
    };
    if (message != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final form = ref.watch(checkoutFormProvider);
    final notifier = ref.read(checkoutFormProvider.notifier);
    final items = ref.watch(cartProvider);
    final totals = ref.watch(totalsProvider);
    final isPlacing = ref.watch(isPlacingProvider);
    const heading = TextStyle(fontSize: 18, fontWeight: FontWeight.bold);

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Shipping address', style: heading),
                const SizedBox(height: 12),
                _field(
                  label: 'Full name',
                  initial: form.fullName,
                  onChanged: notifier.setFullName,
                  error: form.showErrors ? form.fullNameError : null,
                ),
                const SizedBox(height: 12),
                _field(
                  label: 'Street address',
                  initial: form.address,
                  onChanged: notifier.setAddress,
                  error: form.showErrors ? form.addressError : null,
                ),
                const SizedBox(height: 12),
                _field(
                  label: 'City',
                  initial: form.city,
                  onChanged: notifier.setCity,
                  error: form.showErrors ? form.cityError : null,
                ),
                const SizedBox(height: 12),
                _field(
                  label: 'Postal code',
                  initial: form.postalCode,
                  onChanged: notifier.setPostalCode,
                  error: form.showErrors ? form.postalCodeError : null,
                  keyboardType: TextInputType.streetAddress,
                ),
                const SizedBox(height: 24),
                const Text('Payment method', style: heading),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final method in PaymentMethod.values)
                      ChoiceChip(
                        label: Text(method.label),
                        selected: form.paymentMethod == method,
                        onSelected: (_) => notifier.setPaymentMethod(method),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Sample checkout only. No payment is taken.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF6B7785)),
                ),
                const SizedBox(height: 24),
                const Text('Order summary', style: heading),
                const SizedBox(height: 12),
                TotalsSummary(totals: totals),
                const SizedBox(height: 24),
                if (items.isEmpty) ...[
                  const Text(
                    'Your cart is empty. Add a product before you place an order.',
                    style: TextStyle(color: Color(0xFFC62828)),
                  ),
                  const SizedBox(height: 12),
                ],
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: items.isEmpty || isPlacing
                        ? null
                        : () => _placeOrder(context, ref),
                    child: isPlacing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Place order'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
