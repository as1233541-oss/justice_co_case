// The saved orders (newest first), backed by the Hive "orders" box.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../models/order.dart';
import '../repositories/order_repository.dart';

/// main() opens the box and supplies it here (tests supply a temporary box).
final ordersBoxProvider = Provider<Box<String>>(
  (ref) => throw UnimplementedError('ordersBoxProvider must be overridden'),
);

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => OrderRepository(ref.watch(ordersBoxProvider)),
);

class OrderHistoryNotifier extends Notifier<List<Order>> {
  @override
  List<Order> build() => ref.read(orderRepositoryProvider).getAll();

  /// Saves a new order locally; it starts as unsynced (in the sync queue).
  Future<void> add(Order order) async {
    await ref.read(orderRepositoryProvider).save(order);
    state = [order, ...state];
  }

  Future<void> markSynced(String orderId) async {
    final index = state.indexWhere((o) => o.id == orderId);
    if (index == -1) return;
    final updated = state[index].copyWith(synced: true);
    await ref.read(orderRepositoryProvider).save(updated);
    state = [for (final o in state) o.id == orderId ? updated : o];
  }
}

final orderHistoryProvider =
    NotifierProvider<OrderHistoryNotifier, List<Order>>(OrderHistoryNotifier.new);

/// How many orders are still waiting to sync (the size of the sync queue).
final pendingOrdersCountProvider = Provider<int>(
  (ref) => ref.watch(orderHistoryProvider).where((o) => !o.synced).length,
);
