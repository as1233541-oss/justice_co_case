// Cart screen. It reads the cart and the totals from providers only; there is
// no local widget state. Changing a quantity updates the totals straight away
// because totalsProvider is derived from cartProvider.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/cart_provider.dart';
import '../providers/totals_provider.dart';
import '../widgets/cart_item_tile.dart';
import '../widgets/totals_summary.dart';
import 'checkout_screen.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(cartProvider);
    final totals = ref.watch(totalsProvider);

    final list = ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) => CartItemTile(item: items[index]),
    );

    final summary = Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Color(0x14000000), blurRadius: 10, offset: Offset(0, -2)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TotalsSummary(totals: totals),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                      builder: (_) => const CheckoutScreen()),
                ),
                child: const Text('Checkout'),
              ),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your cart'),
        actions: [
          if (items.isNotEmpty)
            TextButton(
              onPressed: () => ref.read(cartProvider.notifier).clear(),
              child: const Text('Clear'),
            ),
        ],
      ),
      body: items.isEmpty
          ? const _EmptyCart()
          : LayoutBuilder(
              builder: (context, constraints) {
                // Wide screens: list on the left, summary panel on the right.
                if (constraints.maxWidth >= 720) {
                  return Row(
                    children: [
                      Expanded(child: list),
                      SizedBox(width: 360, child: summary),
                    ],
                  );
                }
                return Column(children: [Expanded(child: list), summary]);
              },
            ),
    );
  }
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.shopping_cart_outlined,
              size: 64, color: Color(0xFF9AA5B1)),
          const SizedBox(height: 12),
          const Text('Your cart is empty',
              style: TextStyle(fontSize: 16, color: Color(0xFF6B7785))),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Back to shop'),
          ),
        ],
      ),
    );
  }
}
