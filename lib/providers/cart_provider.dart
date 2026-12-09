// Cart state: the list of line items, plus the rules for changing it.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/cart_item.dart';
import '../models/product.dart';

class CartNotifier extends Notifier<List<CartItem>> {
  @override
  List<CartItem> build() => const [];

  /// Adds one unit. Returns false when nothing changed (out of stock, or the
  /// cart already holds all the available stock).
  bool add(Product product) {
    if (product.stock <= 0) return false;
    final index = state.indexWhere((i) => i.product.id == product.id);
    if (index == -1) {
      state = [...state, CartItem(product: product, quantity: 1)];
      return true;
    }
    final item = state[index];
    if (item.quantity >= product.stock) return false;
    _replace(index, item.copyWith(quantity: item.quantity + 1));
    return true;
  }

  /// Sets a quantity. Zero or less removes the line; more than the stock is capped.
  void setQuantity(String productId, int quantity) {
    final index = state.indexWhere((i) => i.product.id == productId);
    if (index == -1) return;
    if (quantity <= 0) {
      remove(productId);
      return;
    }
    final item = state[index];
    final capped = quantity > item.product.stock ? item.product.stock : quantity;
    _replace(index, item.copyWith(quantity: capped));
  }

  void increment(String productId) {
    final index = state.indexWhere((i) => i.product.id == productId);
    if (index != -1) setQuantity(productId, state[index].quantity + 1);
  }

  void decrement(String productId) {
    final index = state.indexWhere((i) => i.product.id == productId);
    if (index != -1) setQuantity(productId, state[index].quantity - 1);
  }

  void remove(String productId) {
    state = state.where((i) => i.product.id != productId).toList();
  }

  void clear() => state = const [];

  void _replace(int index, CartItem item) {
    final updated = [...state];
    updated[index] = item;
    state = updated;
  }
}

final cartProvider =
    NotifierProvider<CartNotifier, List<CartItem>>(CartNotifier.new);

/// Total number of units in the cart (shown as the badge on the cart icon).
final cartCountProvider = Provider<int>(
  (ref) => ref.watch(cartProvider).fold<int>(0, (sum, i) => sum + i.quantity),
);
