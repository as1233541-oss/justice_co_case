// Simulated order placement: builds a confirmation from the current cart,
// then empties the cart and resets the form. No payment is taken.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/order_confirmation.dart';
import 'cart_provider.dart';
import 'checkout_form_provider.dart';
import 'totals_provider.dart';

class OrderNotifier extends Notifier<OrderConfirmation?> {
  @override
  OrderConfirmation? build() => null;

  /// Returns the confirmation, or null if the cart is empty.
  OrderConfirmation? placeOrder() {
    final items = ref.read(cartProvider);
    if (items.isEmpty) return null;

    final confirmation = OrderConfirmation(
      orderId:
          'TF-${DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase()}',
      itemCount: items.fold<int>(0, (sum, i) => sum + i.quantity),
      totalCents: ref.read(totalsProvider).totalCents,
    );

    state = confirmation;
    ref.read(cartProvider.notifier).clear();
    ref.read(checkoutFormProvider.notifier).reset();
    return confirmation;
  }
}

final lastOrderProvider =
    NotifierProvider<OrderNotifier, OrderConfirmation?>(OrderNotifier.new);
