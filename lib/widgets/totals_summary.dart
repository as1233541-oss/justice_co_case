// Subtotal / tax / shipping / total rows. Pure display: it only shows the
// CartTotals it is given.
import 'package:flutter/material.dart';

import '../models/cart_totals.dart';
import '../utils/money.dart';

class TotalsSummary extends StatelessWidget {
  final CartTotals totals;

  const TotalsSummary({super.key, required this.totals});

  @override
  Widget build(BuildContext context) {
    final shipping = totals.shippingCents == 0 && totals.subtotalCents > 0
        ? 'FREE'
        : formatCents(totals.shippingCents);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Row('Subtotal', formatCents(totals.subtotalCents)),
        _Row('Tax (${PricingRules.taxPercent}%)', formatCents(totals.taxCents)),
        _Row('Shipping', shipping),
        const Divider(height: 24),
        _Row('Total', formatCents(totals.totalCents), bold: true),
        if (totals.centsToFreeShipping > 0) ...[
          const SizedBox(height: 8),
          Text(
            'Add ${formatCents(totals.centsToFreeShipping)} more for free shipping',
            style: const TextStyle(fontSize: 12, color: Color(0xFF2E7D32)),
          ),
        ],
      ],
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _Row(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: bold ? 18 : 14,
      fontWeight: bold ? FontWeight.bold : FontWeight.normal,
      color: const Color(0xFF1C2733),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label, style: style), Text(value, style: style)],
      ),
    );
  }
}
