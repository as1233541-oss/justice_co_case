// Network image with a spinner while loading and an icon if it cannot load
// (for example when the device is offline).
import 'package:flutter/material.dart';

class ProductImage extends StatelessWidget {
  final String url;

  const ProductImage({super.key, required this.url});

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const _Placeholder(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
      errorBuilder: (context, error, stack) => const _Placeholder(
        child: Icon(Icons.image_not_supported_outlined,
            color: Color(0xFF9AA5B1), size: 32),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  final Widget child;

  const _Placeholder({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFE9ECEF),
      alignment: Alignment.center,
      child: child,
    );
  }
}
