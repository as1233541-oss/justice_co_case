// A confirmed order as saved on the device. `synced` is false until the
// (fake) server has accepted it; unsynced orders are the sync queue.
class OrderLine {
  final String productId;
  final String name;
  final int quantity;
  final int unitPriceCents;

  const OrderLine({
    required this.productId,
    required this.name,
    required this.quantity,
    required this.unitPriceCents,
  });

  int get lineTotalCents => unitPriceCents * quantity;

  factory OrderLine.fromJson(Map<String, dynamic> json) => OrderLine(
        productId: json['productId'] as String,
        name: json['name'] as String,
        quantity: json['quantity'] as int,
        unitPriceCents: json['unitPriceCents'] as int,
      );

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'name': name,
        'quantity': quantity,
        'unitPriceCents': unitPriceCents,
      };
}

class Order {
  final String id;
  final DateTime createdAt;
  final List<OrderLine> lines;
  final int subtotalCents;
  final int taxCents;
  final int shippingCents;
  final String customerName;
  final String shippingAddress;
  final String paymentMethod;
  final bool synced;

  const Order({
    required this.id,
    required this.createdAt,
    required this.lines,
    required this.subtotalCents,
    required this.taxCents,
    required this.shippingCents,
    required this.customerName,
    required this.shippingAddress,
    required this.paymentMethod,
    required this.synced,
  });

  int get totalCents => subtotalCents + taxCents + shippingCents;

  int get itemCount => lines.fold<int>(0, (sum, l) => sum + l.quantity);

  Order copyWith({bool? synced}) => Order(
        id: id,
        createdAt: createdAt,
        lines: lines,
        subtotalCents: subtotalCents,
        taxCents: taxCents,
        shippingCents: shippingCents,
        customerName: customerName,
        shippingAddress: shippingAddress,
        paymentMethod: paymentMethod,
        synced: synced ?? this.synced,
      );

  factory Order.fromJson(Map<String, dynamic> json) => Order(
        id: json['id'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        lines: (json['lines'] as List<dynamic>)
            .map((e) => OrderLine.fromJson(e as Map<String, dynamic>))
            .toList(),
        subtotalCents: json['subtotalCents'] as int,
        taxCents: json['taxCents'] as int,
        shippingCents: json['shippingCents'] as int,
        customerName: json['customerName'] as String,
        shippingAddress: json['shippingAddress'] as String,
        paymentMethod: json['paymentMethod'] as String,
        synced: json['synced'] as bool,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'lines': lines.map((l) => l.toJson()).toList(),
        'subtotalCents': subtotalCents,
        'taxCents': taxCents,
        'shippingCents': shippingCents,
        'customerName': customerName,
        'shippingAddress': shippingAddress,
        'paymentMethod': paymentMethod,
        'synced': synced,
      };
}
