// One order in the history. Tap to expand the item lines.
import 'package:flutter/material.dart';

import '../models/order.dart';
import '../utils/date_format.dart';
import '../utils/money.dart';
import 'sync_badge.dart';

class OrderTile extends StatelessWidget {
  final Order order;

  const OrderTile({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        title: Row(
          children: [
            Expanded(
              child: Text(
                order.id,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 8),
            SyncBadge(synced: order.synced),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${formatDateTime(order.createdAt)}  |  ${order.itemCount} items  |  ${formatCents(order.totalCents)}',
            style: const TextStyle(fontSize: 13, color: Color(0xFF6B7785)),
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in order.lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text('${line.quantity} x ${line.name}',
                        overflow: TextOverflow.ellipsis),
                  ),
                  const SizedBox(width: 8),
                  Text(formatCents(line.lineTotalCents)),
                ],
              ),
            ),
          const Divider(height: 20),
          Text('Ship to: ${order.customerName}, ${order.shippingAddress}',
              style: const TextStyle(fontSize: 13, color: Color(0xFF6B7785))),
          Text('Payment: ${order.paymentMethod}',
              style: const TextStyle(fontSize: 13, color: Color(0xFF6B7785))),
        ],
      ),
    );
  }
}
