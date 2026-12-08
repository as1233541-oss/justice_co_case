// Detail view opened by tapping a product card. On wide screens the image and
// the details sit side by side (Row); on phones they stack (Column).
import 'package:flutter/material.dart';

import '../models/product.dart';
import '../widgets/product_image.dart';
import '../widgets/stock_badge.dart';

class ProductDetailScreen extends StatelessWidget {
  final Product product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final image = AspectRatio(
      aspectRatio: 4 / 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ProductImage(url: product.imageUrl),
      ),
    );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          product.name,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1C2733),
          ),
        ),
        const SizedBox(height: 8),
        Chip(label: Text(product.category)),
        const SizedBox(height: 12),
        Text(
          product.priceLabel,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Color(0xFF3B5BDB),
          ),
        ),
        const SizedBox(height: 12),
        StockBadge(stock: product.stock),
        const SizedBox(height: 12),
        Text(
          'Product ID: ${product.id}',
          style: const TextStyle(color: Color(0xFF6B7785)),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Product details')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 700) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: image),
                      const SizedBox(width: 24),
                      Expanded(child: details),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [image, const SizedBox(height: 16), details],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
