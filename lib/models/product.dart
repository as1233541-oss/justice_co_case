// A product in the catalogue, read from assets/data/products.json.
class Product {
  final String id;
  final String name;
  final String category;
  final double price;
  final int stock;
  final String imageUrl;

  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.stock,
    required this.imageUrl,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['id'] as String,
        name: json['name'] as String,
        category: json['category'] as String,
        price: (json['price'] as num).toDouble(),
        stock: json['stock'] as int,
        imageUrl: json['image'] as String,
      );

  /// Price in whole cents. All cart maths uses cents to avoid rounding errors.
  int get priceCents => (price * 100).round();

  String get priceLabel => '\$${price.toStringAsFixed(2)}';
}
