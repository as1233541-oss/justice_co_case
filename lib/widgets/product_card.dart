// Product card: image with stock badge, name (max 2 lines) and price.
// The height is fixed from the card width, so the grid can give it an exact
// extent and the text can never overflow (text scale is capped at 1.6x).
import 'package:flutter/material.dart';

import '../models/product.dart';
import 'product_image.dart';
import 'stock_badge.dart';

class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;

  const ProductCard({super.key, required this.product, required this.onTap});

  static const double _maxTextScale = 1.6;

  /// The user's text scale, capped so cards stay a predictable size.
  static double textScaleFor(BuildContext context) => MediaQuery.textScalerOf(context)
      .clamp(minScaleFactor: 1.0, maxScaleFactor: _maxTextScale)
      .scale(1.0);

  /// Height of the text area under the image.
  static double infoHeight(double textScale) => 96 * textScale;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context)
        .clamp(minScaleFactor: 1.0, maxScaleFactor: _maxTextScale);

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: scaler),
      child: Card(
        margin: EdgeInsets.zero,
        color: Colors.white,
        elevation: 1,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: InkWell(
          onTap: onTap,
          child: Column(
            children: [
              AspectRatio(
                aspectRatio: 4 / 3,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ProductImage(url: product.imageUrl),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: StockBadge(stock: product.stock),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: infoHeight(scaler.scale(1.0)),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1C2733),
                        ),
                      ),
                      Text(
                        product.priceLabel,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF3B5BDB),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
