// What the confirmation screen shows after a (simulated) order.
class OrderConfirmation {
  final String orderId;
  final int itemCount;
  final int totalCents;

  const OrderConfirmation({
    required this.orderId,
    required this.itemCount,
    required this.totalCents,
  });
}
