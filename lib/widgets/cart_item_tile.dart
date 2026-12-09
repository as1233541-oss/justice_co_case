// One cart line: thumbnail, name, unit price, quantity stepper, line total.
// Every button calls the cart provider; the tile keeps no state of its own.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/cart_item.dart';
import '../providers/cart_provider.dart';
import '../utils/money.dart';
import 'product_image.dart';

class CartItemTile extends ConsumerWidget {
  final CartItem item;

  const CartItemTile({super.key, required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.read(cartProvider.notifier);
    final id = item.product.id;

    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 64,
                height: 48,
                child: ProductImage(url: item.product.imageUrl),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1C2733),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.product.priceLabel} each',
                    style: const TextStyle(
                        fontSize: 13, color: Color(0xFF6B7785)),
                  ),
                  TextButton(
                    onPressed: () => cart.remove(id),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 32),
                      alignment: Alignment.centerLeft,
                      foregroundColor: const Color(0xFFC62828),
                    ),
                    child: const Text('Remove'),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Decrease quantity',
                      onPressed: () => cart.decrement(id),
                      icon: const Icon(Icons.remove_circle_outline),
                      visualDensity: VisualDensity.compact,
                    ),
                    Text(
                      '${item.quantity}',
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      tooltip: 'Increase quantity',
                      onPressed: item.quantity >= item.product.stock
                          ? null
                          : () => cart.increment(id),
                      icon: const Icon(Icons.add_circle_outline),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                Text(
                  formatCents(item.lineTotalCents),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF3B5BDB),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
