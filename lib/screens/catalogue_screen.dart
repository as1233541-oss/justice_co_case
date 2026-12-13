// Catalogue: search field, wrapping category filter, and a responsive grid.
// LayoutBuilder gives the available width (columns + card size); MediaQuery
// gives the screen width (page padding) and the text scale.
import 'package:flutter/material.dart';

import '../data/product_repository.dart';
import '../models/product.dart';
import '../utils/responsive.dart';
import '../widgets/cart_button.dart';
import '../widgets/order_history_button.dart';
import '../widgets/filter_bar.dart';
import '../widgets/product_card.dart';
import 'product_detail_screen.dart';

class CatalogueScreen extends StatefulWidget {
  final ProductRepository repository;

  const CatalogueScreen({
    super.key,
    this.repository = const ProductRepository(),
  });

  @override
  State<CatalogueScreen> createState() => _CatalogueScreenState();
}

class _CatalogueScreenState extends State<CatalogueScreen> {
  late Future<List<Product>> _productsFuture;
  String _query = '';
  String? _category; // null means "All"

  @override
  void initState() {
    super.initState();
    _productsFuture = widget.repository.loadProducts();
  }

  void _reload() {
    setState(() {
      _productsFuture = widget.repository.loadProducts();
    });
  }

  // Filtering happens in memory on the already loaded list.
  List<Product> _filter(List<Product> all) {
    final q = _query.trim().toLowerCase();
    return all
        .where((p) =>
            (_category == null || p.category == _category) &&
            (q.isEmpty || p.name.toLowerCase().contains(q)))
        .toList();
  }

  void _openDetail(Product product) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailScreen(product: product),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('TaskFlow Shop'),
        actions: const [OrderHistoryButton(), CartButton()],
      ),
      body: FutureBuilder<List<Product>>(
        future: _productsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _LoadError(onRetry: _reload);
          }
          return _buildCatalogue(context, snapshot.data!);
        },
      ),
    );
  }

  Widget _buildCatalogue(BuildContext context, List<Product> all) {
    final categories = all.map((p) => p.category).toSet().toList()..sort();
    final items = _filter(all);
    final pagePadding = MediaQuery.sizeOf(context).width < 600 ? 12.0 : 20.0;
    const spacing = 12.0;

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(pagePadding, pagePadding, pagePadding, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'Search products',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilterBar(
                categories: categories,
                selected: _category,
                onSelected: (value) => setState(() => _category = value),
              ),
              const SizedBox(height: 8),
              Text(
                '${items.length} ${items.length == 1 ? 'product' : 'products'}',
                style: const TextStyle(fontSize: 13, color: Color(0xFF6B7785)),
              ),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const _EmptyResults()
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = columnsForWidth(constraints.maxWidth);
                    final cardWidth = (constraints.maxWidth -
                            pagePadding * 2 -
                            spacing * (columns - 1)) /
                        columns;
                    // 4:3 image + text area = exact card height, so no overflow.
                    final cardHeight = cardWidth * 3 / 4 +
                        ProductCard.infoHeight(ProductCard.textScaleFor(context));

                    return GridView.builder(
                      padding: EdgeInsets.fromLTRB(
                          pagePadding, 4, pagePadding, pagePadding),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: spacing,
                        mainAxisSpacing: spacing,
                        mainAxisExtent: cardHeight,
                      ),
                      itemCount: items.length,
                      itemBuilder: (context, index) => ProductCard(
                        product: items[index],
                        onTap: () => _openDetail(items[index]),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _EmptyResults extends StatelessWidget {
  const _EmptyResults();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off, size: 56, color: Color(0xFF9AA5B1)),
            SizedBox(height: 12),
            Text(
              'No products match your search.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF6B7785)),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  final VoidCallback onRetry;

  const _LoadError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 56, color: Colors.red),
          const SizedBox(height: 12),
          const Text('Could not load the products.'),
          const SizedBox(height: 16),
          ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
