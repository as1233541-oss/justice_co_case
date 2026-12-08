// Small coloured label: In stock / Only N left / Out of stock.
import 'package:flutter/material.dart';

class StockBadge extends StatelessWidget {
  final int stock;

  const StockBadge({super.key, required this.stock});

  @override
  Widget build(BuildContext context) {
    final String label;
    final Color color;
    if (stock == 0) {
      label = 'Out of stock';
      color = const Color(0xFFC62828);
    } else if (stock <= 5) {
      label = 'Only $stock left';
      color = const Color(0xFFEF6C00);
    } else {
      label = 'In stock';
      color = const Color(0xFF2E7D32);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
