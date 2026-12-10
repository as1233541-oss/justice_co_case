// The "server" that orders are synced to. FakeOrderSyncApi runs inside the app
// and stands in for a real endpoint, so the whole project works with no backend.
// To use a real server, implement OrderSyncApi with an HTTP POST and swap it in
// orderSyncApiProvider.
import '../models/order.dart';

class SyncException implements Exception {
  final String message;
  const SyncException(this.message);

  @override
  String toString() => message;
}

abstract class OrderSyncApi {
  /// Completes normally when the server accepted the order; throws SyncException otherwise.
  Future<void> submit(Order order);
}

class FakeOrderSyncApi implements OrderSyncApi {
  final Duration latency;
  final bool Function() isServerUp;

  /// IDs the fake server has accepted. Accepting the same ID twice is harmless.
  final Set<String> received = {};

  FakeOrderSyncApi({
    this.latency = const Duration(milliseconds: 600),
    bool Function()? isServerUp,
  }) : isServerUp = isServerUp ?? (() => true);

  @override
  Future<void> submit(Order order) async {
    await Future<void>.delayed(latency);
    if (!isServerUp()) throw const SyncException('Server unavailable');
    // Server-side validation: an empty or zero-value order is rejected.
    if (order.lines.isEmpty || order.totalCents <= 0) {
      throw const SyncException('Order rejected by server');
    }
    received.add(order.id);
  }
}
