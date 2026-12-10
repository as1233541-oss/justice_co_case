// App bar icon that opens the order history. The badge shows how many orders
// are still waiting to sync.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/order_history_provider.dart';
import '../screens/order_history_screen.dart';

class OrderHistoryButton extends ConsumerWidget {
  const OrderHistoryButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingOrdersCountProvider);
    return IconButton(
      tooltip: 'Order history',
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const OrderHistoryScreen()),
      ),
      icon: Badge(
        isLabelVisible: pending > 0,
        label: Text('$pending'),
        child: const Icon(Icons.receipt_long_outlined),
      ),
    );
  }
}
