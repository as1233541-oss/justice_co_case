// Shown after a (simulated) order. Reads the confirmation from a provider.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/order_provider.dart';
import '../utils/money.dart';
import 'order_history_screen.dart';

class OrderConfirmationScreen extends ConsumerWidget {
  const OrderConfirmationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(lastOrderProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Order confirmation')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: order == null
              ? const Text('No order to show.')
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_circle,
                        size: 72, color: Color(0xFF2E7D32)),
                    const SizedBox(height: 16),
                    const Text('Order placed',
                        style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('Order number: ${order.orderId}'),
                    Text(
                        '${order.itemCount} items, total ${formatCents(order.totalCents)}'),
                    const SizedBox(height: 8),
                    const Text(
                      'Saved on this device and queued for sync.\nThis is a simulated order. No payment was taken.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF6B7785)),
                    ),
                    const SizedBox(height: 24),
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                            builder: (_) => const OrderHistoryScreen()),
                      ),
                      child: const Text('View order history'),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () =>
                          Navigator.of(context).popUntil((r) => r.isFirst),
                      child: const Text('Back to shop'),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
