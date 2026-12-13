// Shared test helpers: fake data sources and product builders.
import 'dart:async';

import 'package:taskflow_shop/data/product_repository.dart';
import 'package:taskflow_shop/models/product.dart';
import 'package:taskflow_shop/providers/network_provider.dart';

/// Returns a fixed list instead of reading the JSON asset.
class FakeProductRepository implements ProductRepository {
  final List<Product> products;

  const FakeProductRepository(this.products);

  @override
  Future<List<Product>> loadProducts() async => products;
}

/// A network status the test can switch on and off.
class FakeNetworkStatus implements NetworkStatus {
  bool online;
  final _controller = StreamController<bool>.broadcast();

  FakeNetworkStatus({this.online = true});

  @override
  Future<bool> get isOnline async => online;

  @override
  Stream<bool> get onChanged => _controller.stream;

  void setOnline(bool value) {
    online = value;
    _controller.add(value);
  }
}

// An address that never resolves, so tests never touch the real network.
// The image widget shows its placeholder icon instead.
Product makeProduct({
  required String id,
  String? name,
  String category = 'Planning',
  double price = 20.00,
  int stock = 20,
}) =>
    Product(
      id: id,
      name: name ?? 'Product $id',
      category: category,
      price: price,
      stock: stock,
      imageUrl: 'https://example.invalid/$id.png',
    );

/// Products named "Product 1" ... "Product N" across three categories.
/// Category of product i: i % 3 == 0 Planning, 1 Focus, 2 Themes.
List<Product> sampleProducts(int count) {
  const categories = ['Planning', 'Focus', 'Themes'];
  return [
    for (var i = 1; i <= count; i++)
      makeProduct(
        id: 'p$i',
        name: 'Product $i',
        category: categories[i % 3],
        price: 10.0 + i,
      ),
  ];
}
