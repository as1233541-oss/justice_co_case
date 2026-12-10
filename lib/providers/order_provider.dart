// Placing an order (simulated payment). The order is saved on the device first
// and then queued for sync. Bad input is rejected with a PlaceOrderError:
//   empty cart, invalid address, double submit, or a failed local save.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/order.dart';
import '../models/order_confirmation.dart';
import 'cart_provider.dart';
import 'checkout_form_provider.dart';
import 'order_history_provider.dart';
import 'sync_provider.dart';
import 'totals_provider.dart';

enum PlaceOrderError { emptyCart, invalidAddress, alreadyPlacing, saveFailed }

class PlaceOrderResult {
  final OrderConfirmation? confirmation;
  final PlaceOrderError? error;

  const PlaceOrderResult.success(OrderConfirmation this.confirmation)
      : error = null;
  const PlaceOrderResult.failure(PlaceOrderError this.error)
      : confirmation = null;
}

/// true while an order is being saved; the Place order button uses it.
final isPlacingProvider = StateProvider<bool>((ref) => false);

class OrderNotifier extends Notifier<OrderConfirmation?> {
  @override
  OrderConfirmation? build() => null;

  Future<PlaceOrderResult> placeOrder() async {
    // Guard 1: double submit. The flag is set before any await, so a second
    // call made while the first is still saving is refused.
    if (ref.read(isPlacingProvider)) {
      return const PlaceOrderResult.failure(PlaceOrderError.alreadyPlacing);
    }

    // Guard 2: empty cart.
    final items = ref.read(cartProvider);
    if (items.isEmpty) {
      return const PlaceOrderResult.failure(PlaceOrderError.emptyCart);
    }

    // Guard 3: invalid address (also turns the field errors on).
    if (!ref.read(checkoutFormProvider.notifier).validate()) {
      return const PlaceOrderResult.failure(PlaceOrderError.invalidAddress);
    }
    final form = ref.read(checkoutFormProvider);

    ref.read(isPlacingProvider.notifier).state = true;
    try {
      final totals = ref.read(totalsProvider);
      final now = DateTime.now();
      final order = Order(
        id: 'TF-${now.microsecondsSinceEpoch.toRadixString(36).toUpperCase()}',
        createdAt: now,
        lines: [
          for (final i in items)
            OrderLine(
              productId: i.product.id,
              name: i.product.name,
              quantity: i.quantity,
              unitPriceCents: i.product.priceCents,
            ),
        ],
        subtotalCents: totals.subtotalCents,
        taxCents: totals.taxCents,
        shippingCents: totals.shippingCents,
        customerName: form.fullName.trim(),
        shippingAddress:
            '${form.address.trim()}, ${form.city.trim()} ${form.postalCode.trim()}',
        paymentMethod: form.paymentMethod.label,
        synced: false,
      );

      // Saved locally first, so it exists even with no network.
      await ref.read(orderHistoryProvider.notifier).add(order);

      final confirmation = OrderConfirmation(
        orderId: order.id,
        itemCount: order.itemCount,
        totalCents: order.totalCents,
      );
      state = confirmation;
      ref.read(cartProvider.notifier).clear();
      ref.read(checkoutFormProvider.notifier).reset();

      // Try to sync right away; if offline it stays queued.
      unawaited(ref.read(syncProvider.notifier).syncPending());
      return PlaceOrderResult.success(confirmation);
    } catch (_) {
      // Nothing was cleared, so the customer can try again.
      return const PlaceOrderResult.failure(PlaceOrderError.saveFailed);
    } finally {
      ref.read(isPlacingProvider.notifier).state = false;
    }
  }
}

final lastOrderProvider =
    NotifierProvider<OrderNotifier, OrderConfirmation?>(OrderNotifier.new);
