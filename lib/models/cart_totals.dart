// Pricing rules and the totals computed from the cart lines.
// All amounts are whole cents.
import 'cart_item.dart';

class PricingRules {
  static const int taxPercent = 8; // sample tax rate
  static const int freeShippingThresholdCents = 5000; // free from $50.00
  static const int flatShippingCents = 599; // $5.99 below the threshold
}

class CartTotals {
  final int subtotalCents;
  final int taxCents;
  final int shippingCents;

  const CartTotals({
    required this.subtotalCents,
    required this.taxCents,
    required this.shippingCents,
  });

  int get totalCents => subtotalCents + taxCents + shippingCents;

  /// How much more the customer must add to get free shipping (0 if already free or empty).
  int get centsToFreeShipping =>
      subtotalCents > 0 && subtotalCents < PricingRules.freeShippingThresholdCents
          ? PricingRules.freeShippingThresholdCents - subtotalCents
          : 0;

  factory CartTotals.fromItems(List<CartItem> items) {
    final subtotal = items.fold<int>(0, (sum, i) => sum + i.lineTotalCents);
    // Integer maths, rounded half up: tax = subtotal * 8% to the nearest cent.
    final tax = (subtotal * PricingRules.taxPercent + 50) ~/ 100;
    final shipping = subtotal == 0 ||
            subtotal >= PricingRules.freeShippingThresholdCents
        ? 0
        : PricingRules.flatShippingCents;
    return CartTotals(
      subtotalCents: subtotal,
      taxCents: tax,
      shippingCents: shipping,
    );
  }
}
