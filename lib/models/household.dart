// A household visited by field workers. Stored in Hive as JSON.
class Household {
  final String id;
  final String name;
  final String address;

  const Household({
    required this.id,
    required this.name,
    required this.address,
  });

  factory Household.fromJson(Map<String, dynamic> json) => Household(
        id: json['id'] as String,
        name: json['name'] as String,
        address: json['address'] as String,
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'address': address};
}
