// Saves orders in a Hive box (one JSON string per order, key = order id).
// Only the Riverpod providers call this class.
import 'dart:convert';

import 'package:hive/hive.dart';

import '../models/order.dart';

class OrderRepository {
  final Box<String> box;

  const OrderRepository(this.box);

  /// Creates the order, or overwrites it (used to flip the synced flag).
  Future<void> save(Order order) => box.put(order.id, json.encode(order.toJson()));

  /// All saved orders, newest first.
  List<Order> getAll() {
    final orders = <Order>[];
    for (final raw in box.values) {
      try {
        orders.add(Order.fromJson(json.decode(raw) as Map<String, dynamic>));
      } catch (_) {
        // Skip a record that cannot be read instead of crashing the app.
      }
    }
    orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return orders;
  }
}
